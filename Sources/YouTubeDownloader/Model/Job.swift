import Foundation

/// Egy videó a letöltési sorban.
@MainActor
final class VideoItem: ObservableObject, Identifiable {
    enum State: Equatable {
        case queued
        case preparing
        case downloading
        case done(file: String, size: Int64)
        case failed(Message)
        case skipped(Message)

        var isActive: Bool { self == .preparing || self == .downloading }
        var isFinished: Bool {
            switch self {
            case .done, .failed, .skipped: return true
            default: return false
            }
        }
    }

    let videoID: String
    @Published var title: String
    @Published var channel: String?
    @Published var duration: Double?
    @Published var state: State { didSet { if state != oldValue { job?.itemChanged() } } }
    @Published var progress = Progress()
    @Published var formatText = ""
    /// Megjegyzés a folyamathoz, pl. „Újrapróbálom…”.
    @Published var note: Message?
    var detail = ""
    var index: Int
    var tab: ChannelTab?
    weak var job: Job?

    nonisolated var id: ObjectIdentifier { ObjectIdentifier(self) }
    /// Külön azonosító a „Most töltődik” kártyának.
    nonisolated var activeID: String { "aktiv-\(id.hashValue)" }

    init(videoID: String, title: String, duration: Double? = nil, index: Int = 0, tab: ChannelTab? = nil, state: State = .queued) {
        self.videoID = videoID; self.title = title; self.duration = duration
        self.index = index; self.tab = tab; self.state = state
    }

    var url: URL { URL(string: "https://www.youtube.com/watch?v=\(videoID)")! }
    var thumbnail: URL { URL(string: "https://i.ytimg.com/vi/\(videoID)/mqdefault.jpg")! }

    var file: URL? {
        if case .done(let path, _) = state { return URL(fileURLWithPath: path) }
        return nil
    }
}

/// Egy hozzáadott link: önálló videó, lejátszási lista vagy csatorna.
@MainActor
final class Job: ObservableObject, Identifiable {
    enum Kind: String, Codable { case video, playlist, channel }
    enum State: Equatable {
        case listing(Int)
        case ready
        case failed(Message)
    }

    struct Counts: Equatable {
        var total = 0, done = 0, failed = 0, skipped = 0, active = 0
        var bytes: Int64 = 0
        var finished: Int { done + failed + skipped }
        var remaining: Int { total - finished }
    }

    nonisolated let id = UUID()
    let kind: Kind
    let link: Link
    /// A letöltési mappa a hozzáadás pillanatában.
    let baseFolder: URL
    let quality: Quality
    @Published var title: String
    @Published var state: State
    @Published var expanded = true
    @Published private(set) var items: [VideoItem] = []
    @Published private(set) var counts = Counts()
    weak var model: AppModel?

    init(kind: Kind, link: Link, baseFolder: URL, quality: Quality, title: String, state: State) {
        self.kind = kind; self.link = link; self.baseFolder = baseFolder
        self.quality = quality; self.title = title; self.state = state
    }

    func setItems(_ new: [VideoItem]) {
        new.forEach { $0.job = self }
        items = new
        recount()
    }

    private var batching = false

    func itemChanged() {
        guard !batching else { return }
        recount()
        model?.jobChanged()
    }

    /// Sok videó állapotának módosítása egyetlen összesítéssel.
    func batch(_ body: () -> Void) {
        batching = true
        body()
        batching = false
        itemChanged()
    }

    private func recount() {
        var c = Counts()
        c.total = items.count
        for item in items {
            switch item.state {
            case .done(_, let size): c.done += 1; c.bytes += size
            case .failed: c.failed += 1
            case .skipped: c.skipped += 1
            case .preparing, .downloading: c.active += 1
            case .queued: break
            }
        }
        if c != counts { counts = c }
    }

    /// A lista vagy csatorna saját mappája.
    var folder: URL {
        kind == .video ? baseFolder : baseFolder.appendingPathComponent(FileNaming.sanitize(title, fallback: "YouTube"), isDirectory: true)
    }

    /// Nyelvváltás után is a már meglévő almappa marad érvényben, különben az app mindent újra letöltene.
    func folder(for item: VideoItem) -> URL {
        guard let names = item.tab?.folderNames, let first = names.first else { return folder }
        let base = folder
        let existing = names.first { FileManager.default.fileExists(atPath: base.appendingPathComponent($0).path) }
        return base.appendingPathComponent(existing ?? item.tab?.title.text ?? first, isDirectory: true)
    }

    /// A félkész letöltés rejtett mappája; a hangé külön van, hogy a kép és a hang egyszerre is tölthető legyen.
    func workFolder(for item: VideoItem) -> URL {
        folder(for: item).appendingPathComponent(".letoltes", isDirectory: true)
            .appendingPathComponent(workFolderName(for: item), isDirectory: true)
    }

    func workFolderName(for item: VideoItem) -> String { item.videoID + (quality.isAudio ? "-" + quality.variant : "") }

    func filePrefix(for item: VideoItem) -> String {
        kind == .playlist ? FileNaming.indexPrefix(item.index, of: max(items.count, item.index)) : ""
    }

    var webURL: URL? {
        switch link {
        case .video(let id), .videoInPlaylist(let id, _): return URL(string: "https://www.youtube.com/watch?v=\(id)")
        case .playlist(let id): return URL(string: "https://www.youtube.com/playlist?list=\(id)")
        case .channel(let path, let tab): return URL(string: "https://www.youtube.com/\(path)" + (tab.map { "/\($0.rawValue)" } ?? ""))
        }
    }
}
