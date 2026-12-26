import Foundation

/// Lejátszási listák és csatornák tartalmának felsorolása.
struct ListedVideo: Equatable {
    var id: String
    var title: String
    var duration: Double?
    /// 1-től induló sorszám a listában.
    var index: Int
    var tab: ChannelTab?
    /// Ha már a felsorolásból tudható, hogy nem letölthető.
    var unavailable: Message?
}

struct Listing {
    var title: String?
    var videos: [ListedVideo] = []
}

final class Lister: @unchecked Sendable {
    private let lock = NSLock()
    private var current: LineProcess?
    private var cancelled = false

    func cancel() {
        lock.lock(); defer { lock.unlock() }
        cancelled = true
        current?.stop()
    }

    func cancelNow() {
        lock.lock(); defer { lock.unlock() }
        cancelled = true
        current?.stopNow()
    }

    private func begin() -> LineProcess? {
        lock.lock(); defer { lock.unlock() }
        guard !cancelled else { return nil }
        let p = LineProcess()
        current = p
        return p
    }

    private var isCancelled: Bool {
        lock.lock(); defer { lock.unlock() }
        return cancelled
    }

    /// `nil`: megszakították.
    func list(_ link: Link, tabs: [ChannelTab], tools: Tools, onCount: @escaping @Sendable (Int) -> Void) async -> Result<Listing, EngineError>? {
        switch link {
        case .playlist(let id):
            let (listing, error) = await read("https://www.youtube.com/playlist?list=" + id, tab: nil, tools: tools, already: 0, onCount: onCount)
            if isCancelled { return nil }
            // Hálózati vagy korlátozási hibánál nem adunk vissza hiányos listát.
            if let error, [.blocked, .offline, .transient].contains(error.kind) { return .failure(error) }
            if listing.videos.isEmpty { return .failure(error ?? EngineError(.permanent, "Ez a lejátszási lista üres vagy nem nyilvános.")) }
            return .success(listing)

        case .channel(let path, let only):
            var all = Listing(), seen = Set<String>(), firstError: EngineError?
            for tab in only.map({ [$0] }) ?? tabs {
                let (part, error) = await read("https://www.youtube.com/\(path)/\(tab.rawValue)", tab: tab, tools: tools, already: all.videos.count, onCount: onCount)
                if isCancelled { return nil }
                all.title = all.title ?? part.title
                all.videos += part.videos.filter { seen.insert($0.id).inserted }
                if let error, !error.detail.lowercased().contains("does not have a") {
                    firstError = firstError ?? error
                    if [.blocked, .offline, .transient].contains(error.kind) { return .failure(error) }
                }
            }
            if all.videos.isEmpty { return .failure(firstError ?? EngineError(.permanent, "Ezen a csatornán nem találok letölthető videót.")) }
            return .success(all)

        case .video, .videoInPlaylist:
            return .success(Listing())
        }
    }

    private func read(_ url: String, tab: ChannelTab?, tools: Tools, already: Int,
                      onCount: @escaping @Sendable (Int) -> Void) async -> (Listing, EngineError?) {
        final class Box: @unchecked Sendable { var listing = Listing(); var errors: [String] = [] }
        let box = Box()
        guard let process = begin() else { return (box.listing, nil) }
        var args = ["--ignore-config", "--no-update", "--flat-playlist", "--lazy-playlist", "--ignore-errors", "--no-warnings",
                    "--retries", "5", "--extractor-retries", "3", "--socket-timeout", "20",
                    "--print", "%(.{id,title,duration,live_status,availability,playlist_title,playlist_channel,playlist_uploader,playlist_index})j"]
        if let js = tools.jsRuntime { args += ["--js-runtimes", js] }
        let code = await process.run(tools.ytdlp, args + ["--", url], environment: Tools.environment) { stream, line in
            if stream == .err {
                if line.hasPrefix("ERROR:") { box.errors.append(line) }
                return
            }
            guard let v = Self.parse(line, tab: tab, position: box.listing.videos.count + 1, into: &box.listing.title) else { return }
            box.listing.videos.append(v)
            let n = already + box.listing.videos.count
            if n < 10 || n % 10 == 0 { onCount(n) }
        }
        onCount(already + box.listing.videos.count)
        return (box.listing, code == 0 || box.errors.isEmpty && !box.listing.videos.isEmpty ? nil : EngineError.classify(box.errors))
    }

    static func parse(_ line: String, tab: ChannelTab?, position: Int, into title: inout String?) -> ListedVideo? {
        guard line.hasPrefix("{"), let o = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
              let id = o["id"] as? String, Link.isVideoID(id) else { return nil }
        if title == nil {
            title = tab == nil ? o["playlist_title"] as? String : (o["playlist_channel"] ?? o["playlist_uploader"]) as? String
        }
        let name = o["title"] as? String ?? ""
        var unavailable: Message?
        switch name {
        case "[Private video]": unavailable = "Privát videó."
        case "[Deleted video]": unavailable = "A videót törölték."
        case "[Unavailable video]": unavailable = "A videó nem elérhető."
        default: break
        }
        switch o["live_status"] as? String {
        case "is_live": unavailable = "Most zajló élő adás – a vége után tölthető le."
        case "is_upcoming": unavailable = "Még nem kezdődött el (premier vagy élő adás)."
        default: break
        }
        switch o["availability"] as? String {
        case "subscriber_only": unavailable = "Csak a csatorna támogató tagjai nézhetik meg."
        case "premium_only": unavailable = "Fizetős tartalom."
        case "private": unavailable = "Privát videó."
        default: break
        }
        return ListedVideo(id: id, title: name.isEmpty ? id : name, duration: (o["duration"] as? NSNumber)?.doubleValue,
                           index: (o["playlist_index"] as? NSNumber)?.intValue ?? position, tab: tab, unavailable: unavailable)
    }
}
