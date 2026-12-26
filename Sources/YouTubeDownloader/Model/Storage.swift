import Foundation

/// A letöltési sor mentése, hogy egy többnapos csatornaletöltés újraindítás után is folytatható legyen.
struct SavedQueue: Codable {
    struct Item: Codable {
        var id: String
        var title: String
        var channel: String?
        var duration: Double?
        var index: Int
        var tab: ChannelTab?
        var status: String
        /// Kész videónál a fájl útvonala, egyébként az üzenet magyar eredetije.
        var text: String?
        var args: [String]?
        var size: Int64?
        var format: String?
    }

    struct Entry: Codable {
        var kind: Job.Kind
        var video: String?
        var playlist: String?
        var channel: String?
        var channelTab: ChannelTab?
        var folder: String
        var quality: Quality
        var title: String
        var expanded: Bool
        var needsListing: Bool
        var items: [Item]
    }

    var jobs: [Entry]
}

@MainActor
extension SavedQueue.Entry {
    init(_ job: Job) {
        var video: String?, playlist: String?, channel: String?, tab: ChannelTab?
        switch job.link {
        case .video(let id), .videoInPlaylist(let id, _): video = id
        case .playlist(let id): playlist = id
        case .channel(let path, let t): channel = path; tab = t
        }
        let items = job.items.map { i -> SavedQueue.Item in
            var status = "queued", text: String?, args: [String]?, size: Int64?
            switch i.state {
            case .queued, .preparing, .downloading: break
            case .done(let file, let s): status = "done"; text = file; size = s
            case .failed(let m): status = "failed"; text = m.key; args = m.args
            case .skipped(let m): status = "skipped"; text = m.key; args = m.args
            }
            return .init(id: i.videoID, title: i.title, channel: i.channel, duration: i.duration, index: i.index, tab: i.tab,
                         status: status, text: text, args: args.flatMap { $0.isEmpty ? nil : $0 }, size: size, format: i.formatText.isEmpty ? nil : i.formatText)
        }
        self.init(kind: job.kind, video: video, playlist: playlist, channel: channel, channelTab: tab, folder: job.baseFolder.path,
                  quality: job.quality, title: job.title, expanded: job.expanded, needsListing: job.state != .ready, items: items)
    }

    func makeJob() -> Job? {
        let link: Link
        if let video { link = .video(id: video) }
        else if let playlist { link = .playlist(id: playlist) }
        else if let channel { link = .channel(path: channel, tab: channelTab) }
        else { return nil }
        let job = Job(kind: kind, link: link, baseFolder: URL(fileURLWithPath: folder, isDirectory: true), quality: quality, title: title,
                      state: needsListing ? .listing(0) : .ready)
        job.expanded = expanded
        job.setItems(items.map { i in
            let state: VideoItem.State
            switch i.status {
            case "done": state = .done(file: i.text ?? "", size: i.size ?? 0)
            case "failed": state = .failed(Message(key: i.text ?? "", args: i.args ?? []))
            case "skipped": state = .skipped(Message(key: i.text ?? "", args: i.args ?? []))
            default: state = .queued
            }
            let item = VideoItem(videoID: i.id, title: i.title, duration: i.duration, index: i.index, tab: i.tab, state: state)
            item.channel = i.channel
            item.formatText = i.format ?? ""
            return item
        })
        return job
    }
}

/// Nyilvántartás a már letöltött videókról: egy csatorna vagy lista újbóli hozzáadásakor csak az új videók jönnek le.
@MainActor
final class Archive {
    struct Record: Codable { var file: String; var size: Int64; var format: String? }

    private var records: [String: Record] = [:]
    private var dirty = false

    init() {
        records = AppPaths.load([String: Record].self, from: AppPaths.archive) ?? [:]
    }

    private func key(_ id: String, _ folder: URL, _ quality: Quality) -> String {
        id + "|" + folder.standardizedFileURL.path + (quality.isAudio ? "|" + quality.variant : "")
    }

    /// Csak akkor számít meglévőnek, ha a fájl még ott van, ahová letöltöttük.
    func existing(_ id: String, in folder: URL, _ quality: Quality) -> Record? {
        guard let r = records[key(id, folder, quality)], FileManager.default.fileExists(atPath: r.file) else { return nil }
        return r
    }

    func add(_ id: String, folder: URL, quality: Quality, file: URL, size: Int64, format: String) {
        records[key(id, folder, quality)] = Record(file: file.path, size: size, format: format)
        dirty = true
    }

    func forget(_ id: String, folder: URL, _ quality: Quality) {
        if records.removeValue(forKey: key(id, folder, quality)) != nil { dirty = true }
    }

    /// A mentendő állapot, ha volt változás; a kiírás a háttérben történik.
    func takeChanges() -> [String: Record]? {
        guard dirty else { return nil }
        dirty = false
        return records
    }
}
