import AppKit
import Combine
import Network

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    enum Pause: Equatable {
        case user
        /// Az előző futásból maradt sor.
        case restored
        /// Átmeneti akadály (pl. a YouTube korlátoz): magától újraindul.
        case waiting(Message, until: Date)
        case offline
        case problem(Message)
    }

    struct Stats: Equatable {
        var total = 0, finished = 0, failed = 0
        var bytes: Int64 = 0
        var speed: Double = 0
        var fraction: Double = 0
        var eta: Double?
        var remainingBytes: Int64?
        var free: Int64?
    }

    /// Az összesítés külön figyelhető: másodpercenként többször változik, és csak az alsó sávot kell újrarajzolnia.
    final class LiveStats: ObservableObject {
        @Published fileprivate(set) var value = Stats()
    }

    /// A felület ritkán változó kapcsolói.
    struct Flags: Equatable { var hasQueued = false, canClear = false, hasFailed = false }

    struct PlaylistChoice: Identifiable { let id = UUID(); var video: String; var list: String }

    enum EngineState: Equatable {
        case searching
        case missing
        case ready(Tools)
    }

    enum UpdateState: Equatable {
        case idle
        case available(String)
        case installing
        case failed(Message)
        case installed(String)
    }

    // MARK: Állapot

    @Published private(set) var jobs: [Job] = []
    @Published private(set) var active: [VideoItem] = []
    @Published private(set) var pause: Pause?
    let live = LiveStats()
    var stats: Stats { live.value }
    @Published private(set) var flags = Flags()
    @Published private(set) var engine: EngineState = .searching
    @Published private(set) var update: UpdateState = .idle
    @Published var linkText = ""
    @Published var linkError: Message?
    @Published var choice: PlaylistChoice?

    // MARK: Beállítások

    /// `nil`: a rendszer nyelve.
    @Published var language: Language? {
        // Még a felület újrarajzolása előtt kell váltani.
        willSet { L10n.current = newValue ?? .system }
        didSet { if persists { Language.override = language } }
    }
    /// Az AppKit saját menüpontjai csak indításkor vesznek fel nyelvet.
    private let launchLanguage: Language
    var languageNeedsRestart: Bool { L10n.current != launchLanguage }

    @Published var folder: URL { didSet { save("folder", folder.path); refreshStats() } }
    @Published var quality: Quality { didSet { save("quality", quality.rawValue) } }
    @Published var audioOnly: Bool { didSet { save("audioOnly", audioOnly) } }
    @Published var audioQuality: Quality { didSet { save("audioQuality", audioQuality.rawValue) } }
    /// Amivel a most hozzáadott link letöltődik.
    var chosenQuality: Quality { audioOnly ? audioQuality : quality }
    @Published var parallel: Int { didSet { save("parallel", parallel); pump() } }
    @Published var includeShorts: Bool { didSet { save("includeShorts", includeShorts) } }
    @Published var includeStreams: Bool { didSet { save("includeStreams", includeStreams) } }

    /// A tesztek és az előnézet nem írnak a felhasználó beállításaiba.
    var persists = true
    /// A csatorna/lista videói közti szünet (mp) – kíméli a YouTube-ot, így kisebb eséllyel korlátoz.
    var gap: ClosedRange<Double> = 1.5...4
    var retryDelays: [Double] = [5, 20]
    var blockedDelay: Double = 30 * 60
    var offlineDelay: Double = 60

    private let archive = Archive()
    private var downloaders: [ObjectIdentifier: Downloader] = [:]
    private var stopReason: [ObjectIdentifier: StopReason] = [:]
    private var listers: [UUID: Lister] = [:]
    private var ticker: Timer?
    private var saveWork: DispatchWorkItem?
    private var resumeWork: DispatchWorkItem?
    private let network = NWPathMonitor()
    private var online = true
    private var activity: NSObjectProtocol?
    private var longSpeed = 0.0
    private var lastGroupFinish = Date.distantPast
    private var free: Int64?
    private var freeCheckedAt = Date.distantPast
    private var freeCheckedFor: URL?

    private enum StopReason { case pause, remove, skip }

    private init() {
        let d = AppPaths.defaults
        language = Language.override
        launchLanguage = L10n.current
        folder = d.string(forKey: "folder").map { URL(fileURLWithPath: $0, isDirectory: true) } ?? AppPaths.defaultFolder
        quality = d.string(forKey: "quality").flatMap(Quality.init).flatMap { $0.isAudio ? nil : $0 } ?? .best
        audioOnly = d.bool(forKey: "audioOnly")
        audioQuality = d.string(forKey: "audioQuality").flatMap(Quality.init).flatMap { $0.isAudio ? $0 : nil } ?? .audioBest
        parallel = min(4, max(1, d.object(forKey: "parallel") as? Int ?? 1))
        includeShorts = d.object(forKey: "includeShorts") as? Bool ?? true
        includeStreams = d.object(forKey: "includeStreams") as? Bool ?? true
    }

    private func save(_ key: String, _ value: Any) {
        if persists { AppPaths.defaults.set(value, forKey: key) }
    }

    /// Indítás: motor keresése, előző sor visszatöltése.
    func launch(restore: Bool = true, checkUpdates: Bool = true) {
        network.pathUpdateHandler = { [weak self] path in
            let ok = path.status != .unsatisfied
            Task { @MainActor in self?.networkChanged(ok) }
        }
        network.start(queue: .global(qos: .utility))
        if restore { restoreQueue() }
        refreshStats()
        Task {
            await locateEngine()
            if let tools { Task.detached(priority: .utility) { Tools.removeOldEngines(keeping: tools) } }
            if checkUpdates { await self.checkForUpdate() }
        }
    }

    // MARK: Motor

    var tools: Tools? {
        if case .ready(let t) = engine { return t }
        return nil
    }

    func locateEngine() async {
        let found = await Tools.locate()
        engine = found.map { .ready($0) } ?? .missing
        startPendingListings()
        pump()
    }

    func checkForUpdate() async {
        guard let tools, let latest = try? await EngineUpdater.latest() else { return }
        if Tools.isNewer(latest.version, than: tools.version) { update = .available(latest.version) }
    }

    func installEngine() {
        guard update != .installing else { return }
        update = .installing
        Task {
            do {
                let release = try await EngineUpdater.latest()
                if let tools, !Tools.isNewer(release.version, than: tools.version) {
                    update = .installed(tools.version)
                    return
                }
                try await EngineUpdater.install(release)
                await locateEngine()
                update = .installed(release.version)
            } catch {
                update = .failed((error as? EngineUpdater.UpdateError)?.message ?? "\(error.localizedDescription)")
            }
        }
    }

    func dismissUpdate() { update = .idle }

    // MARK: Hozzáadás

    func submit() {
        let words = linkText.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !words.isEmpty else { return }
        linkError = nil
        var rejected: [String] = []
        for word in words {
            switch Link.parse(word) {
            case .failure(let e):
                linkError = e.message
                rejected.append(word)
            case .success(.videoInPlaylist(let v, let l)) where words.count == 1:
                choice = PlaylistChoice(video: v, list: l)
            case .success(.videoInPlaylist(let v, _)):
                add(.video(id: v))
            case .success(let link):
                add(link)
            }
        }
        // A hibás link ott marad, hogy javítható legyen.
        linkText = rejected.joined(separator: " ")
    }

    func submit(text: String) {
        linkText = text
        submit()
    }

    func add(_ link: Link) {
        let quality = chosenQuality
        // A kép és a hang külön elem: ugyanaz a link mindkét módon letölthető.
        if let existing = jobs.first(where: { $0.link == link && $0.baseFolder == folder && $0.quality.variant == quality.variant }) {
            revive(existing)
        } else {
            let kind: Job.Kind
            switch link {
            case .video, .videoInPlaylist: kind = .video
            case .playlist: kind = .playlist
            case .channel: kind = .channel
            }
            let job = Job(kind: kind, link: link, baseFolder: folder, quality: quality,
                          title: kind == .video ? tr("Videó") : kind == .playlist ? tr("Lejátszási lista") : tr("Csatorna"),
                          state: kind == .video ? .ready : .listing(0))
            job.model = self
            if case .video(let id) = link { job.setItems([VideoItem(videoID: id, title: "youtube.com/watch?v=" + id)]) }
            jobs.insert(job, at: 0)
            if kind != .video { startListing(job) }
        }
        // Új link hozzáadása egyben indítás is.
        if pause == .user || pause == .restored { resume() } else if case .problem = pause { resume() } else { pump() }
        scheduleSave()
    }

    /// Már a listában lévő link újbóli megadása: listánál, csatornánál az új videókat keresi meg, videónál újrapróbálja.
    private func revive(_ job: Job) {
        if job.kind == .video {
            guard let item = job.items.first, !item.state.isActive, item.state != .queued else { return }
            if let file = item.file, FileManager.default.fileExists(atPath: file.path) {
                linkError = job.quality.isAudio ? "Ennek a videónak a hangját már letöltötted ebbe a mappába." : "Ezt a videót már letöltötted ebbe a mappába."
                return
            }
            requeue(item)
        } else {
            refresh(job)
        }
    }

    // MARK: Listázás

    func refresh(_ job: Job) {
        guard job.kind != .video, listers[job.id] == nil else { return }
        job.state = .listing(0)
        startListing(job)
    }

    private func startPendingListings() {
        for job in jobs { if case .listing = job.state { startListing(job) } }
    }

    private func startListing(_ job: Job) {
        // Az előző futásból maradt, félbehagyott listázás a „Folytatás” gombra vár.
        guard let tools, listers[job.id] == nil, pause != .restored else { return }
        let lister = Lister()
        listers[job.id] = lister
        var tabs: [ChannelTab] = [.videos]
        if includeShorts { tabs.append(.shorts) }
        if includeStreams { tabs.append(.streams) }
        updateActivity()
        Task {
            let result = await lister.list(job.link, tabs: tabs, tools: tools) { n in
                Task { @MainActor in
                    if case .listing = job.state { job.state = .listing(n) }
                }
            }
            listers[job.id] = nil
            guard let result, jobs.contains(where: { $0 === job }) else { updateActivity(); return }
            switch result {
            case .success(let listing): apply(listing, to: job)
            case .failure(let e):
                switch e.kind {
                // Nem a lista hibája: listázásra várva marad, és a várakozás végén a sorral együtt folytatódik.
                case .blocked: job.state = .listing(0); wait(e.message, blockedDelay)
                case .offline:
                    job.state = .listing(0)
                    if online { wait("Nem érem el a YouTube-ot.", offlineDelay) } else { pauseQueue(.offline) }
                default:
                    // Frissítéskor a meglévő tartalom megmarad.
                    job.state = job.items.isEmpty ? .failed(e.message) : .ready
                    if !job.items.isEmpty { linkError = "\(job.title): \(e.message)" }
                }
            }
            jobChanged()
            pump()
        }
    }

    private func apply(_ listing: Listing, to job: Job) {
        if job.items.isEmpty, let t = listing.title, !t.isEmpty { job.title = t }
        let old = Dictionary(job.items.map { ($0.videoID, $0) }, uniquingKeysWith: { a, _ in a })
        var items: [VideoItem] = []
        var listed = Set<String>()
        // A mappa fülenként azonos; több ezer videónál számít, hogy csak egyszer keressük meg.
        var folders: [ChannelTab?: URL] = [:]
        for v in listing.videos where listed.insert(v.id).inserted {
            if let item = old[v.id] {
                item.index = v.index
                items.append(item)
                continue
            }
            let item = VideoItem(videoID: v.id, title: v.title, duration: v.duration, index: v.index, tab: v.tab)
            if job.kind == .channel { item.channel = job.title }
            items.append(item)
            let folder = folders[v.tab] ?? job.folder(for: item)
            folders[v.tab] = folder
            if let r = archive.existing(v.id, in: folder, job.quality) {
                item.state = .done(file: r.file, size: r.size)
                item.formatText = r.format ?? ""
            } else if let why = v.unavailable {
                item.state = .skipped(why)
            }
        }
        // Ami időközben lekerült a listáról, de nálunk megvan, megtartjuk.
        items += job.items.filter { !listed.contains($0.videoID) }
        if job.items.isEmpty { job.expanded = items.count <= 40 }
        job.setItems(items)
        job.state = .ready
    }

    func retryListing(_ job: Job) {
        job.state = .listing(0)
        if pause == .restored { resume() } else { startListing(job) }
    }

    // MARK: Sor

    private func nextQueued() -> VideoItem? {
        // Az önálló videók megelőzik a hosszú listákat, hogy ne kelljen egy teljes csatornát kivárni.
        for job in jobs.reversed() where job.kind == .video && job.counts.remaining > job.counts.active {
            if let item = job.items.first(where: { $0.state == .queued }) { return item }
        }
        for job in jobs.reversed() where job.kind != .video && job.state == .ready && job.counts.remaining > job.counts.active {
            if let item = job.items.first(where: { $0.state == .queued }) { return item }
        }
        return nil
    }

    func pump() {
        if pause == nil, tools?.ffmpegFolder != nil || ProcessInfo.processInfo.environment["YTD_ENGINE"] != nil, tools != nil {
            while active.count < parallel, let item = nextQueued() { start(item) }
        }
        updateActivity()
    }

    private func start(_ item: VideoItem) {
        guard let job = item.job, let tools else { return }
        // Időközben egy másik lista már letölthette ugyanebbe a mappába.
        if job.kind != .video, let r = archive.existing(item.videoID, in: job.folder(for: item), job.quality) {
            item.formatText = r.format ?? ""
            item.state = .done(file: r.file, size: r.size)
            return
        }
        item.note = nil
        item.detail = ""
        item.state = .preparing
        active.append(item)
        let downloader = Downloader()
        downloaders[item.id] = downloader
        Task {
            let outcome = await perform(item, job: job, downloader: downloader, tools: tools)
            finish(item, job: job, outcome)
        }
    }

    private func perform(_ item: VideoItem, job: Job, downloader: Downloader, tools: Tools) async -> Downloader.Outcome {
        let folder = job.folder(for: item)
        guard AppPaths.isVolumeMounted(for: folder) else {
            return .failed(EngineError(.folderMissing, "Nincs csatlakoztatva a letöltési mappa meghajtója."))
        }
        if job.kind != .video {
            let wait = Double.random(in: gap) - Date().timeIntervalSince(lastGroupFinish)
            await Self.sleep(wait, downloader)
        }
        var attempt = 0
        while true {
            if downloader.isCancelled { return .cancelled }
            let outcome = await downloader.run(id: item.videoID, workFolder: job.workFolder(for: item), quality: job.quality, tools: tools) { event in
                Task { @MainActor in self.apply(event, to: item) }
            }
            guard case .failed(let e) = outcome, e.kind == .transient, attempt < retryDelays.count, !downloader.isCancelled else { return outcome }
            if !online { return .failed(EngineError(.offline, "Nincs internetkapcsolat.", detail: e.detail)) }
            item.note = "Megszakadt a kapcsolat, újrapróbálom…"
            item.progress.speed = 0
            await Self.sleep(retryDelays[attempt], downloader)
            attempt += 1
        }
    }

    /// Várakozás, ami a letöltés megszakításakor azonnal véget ér.
    private static func sleep(_ seconds: Double, _ downloader: Downloader) async {
        let until = Date().addingTimeInterval(seconds)
        while Date() < until, !downloader.isCancelled { try? await Task.sleep(for: .milliseconds(100)) }
    }

    private func apply(_ event: Downloader.Event, to item: VideoItem) {
        guard item.state.isActive else { return }
        switch event {
        case .info(let info, let progress):
            if !info.title.isEmpty { item.title = info.title }
            item.channel = info.channel ?? item.channel
            item.duration = info.duration ?? item.duration
            item.formatText = item.job?.quality.formatText(info) ?? info.formatText
            item.progress = progress
            if item.job?.kind == .video { item.job?.title = item.title }
        case .progress(let p):
            // Az események külön feladatokban érkeznek; egy régebbi ne írja felül az újabbat.
            guard p.fraction >= item.progress.fraction else { return }
            item.note = nil
            item.progress = p
        }
        if item.state != .downloading { item.state = .downloading }
    }

    private func finish(_ item: VideoItem, job: Job, _ outcome: Downloader.Outcome) {
        downloaders[item.id] = nil
        active.removeAll { $0 === item }
        let reason = stopReason.removeValue(forKey: item.id)
        let folder = job.folder(for: item)
        let work = job.workFolder(for: item)
        if job.kind != .video { lastGroupFinish = Date() }
        item.note = nil

        switch outcome {
        // Pont a befejezéskor vették le vagy hagyták ki.
        case .finished where reason == .remove: cleanUp(work)
        case .finished where reason == .skip: item.state = .skipped("Kihagyva."); cleanUp(work)
        case .finished(let file, let info):
            if let info, !info.title.isEmpty { item.title = info.title; item.formatText = job.quality.formatText(info) }
            let target = FileNaming.destination(title: item.title, id: item.videoID, prefix: job.filePrefix(for: item), ext: file.pathExtension, in: folder)
            do {
                try FileManager.default.moveItem(at: file, to: target)
                let size = (try? FileManager.default.attributesOfItem(atPath: target.path)[.size] as? NSNumber)?.int64Value ?? 0
                archive.add(item.videoID, folder: folder, quality: job.quality, file: target, size: size, format: item.formatText)
                item.progress.fraction = 1
                item.state = .done(file: target.path, size: size)
                cleanUp(work)
            } catch {
                item.detail = error.localizedDescription
                item.state = .failed("A kész fájlt nem sikerült a helyére tenni.")
            }
        case .cancelled:
            switch reason {
            case .remove: cleanUp(work)
            case .skip: item.state = .skipped("Kihagyva."); cleanUp(work)
            case .pause, nil: item.progress.speed = 0; item.state = .queued
            }
        case .failed(let e):
            item.detail = e.detail
            item.progress.speed = 0
            switch e.kind {
            case .permanent, .transient:
                item.state = .failed(e.message)
                // Félkész adat nélkül a munkamappa felesleges; ha van, az újrapróbálás onnan folytatja.
                if let rest = try? FileManager.default.contentsOfDirectory(atPath: work.path), rest.isEmpty { cleanUp(work) }
            case .skipped: item.state = .skipped(e.message); cleanUp(work)
            // Ezek nem a videó hibái: a videó visszakerül a sorba, és az egész sor vár.
            case .blocked: item.state = .queued; wait(e.message, blockedDelay)
            case .offline:
                item.state = .queued
                if online { wait("Nem érem el a YouTube-ot.", offlineDelay) } else { pauseQueue(.offline) }
            case .diskFull, .folderMissing: item.state = .queued; pauseQueue(.problem(e.message))
            }
        }
        refreshStats()
        scheduleSave()
        pump()
    }

    private func cleanUp(_ work: URL) {
        let fm = FileManager.default
        try? fm.removeItem(at: work)
        let parent = work.deletingLastPathComponent()
        if let rest = try? fm.contentsOfDirectory(atPath: parent.path), rest.isEmpty { try? fm.removeItem(at: parent) }
    }

    // MARK: Vezérlés

    var hasQueued: Bool {
        jobs.contains { job in
            if case .listing = job.state { return true }
            return job.counts.remaining > 0
        }
    }

    func togglePause() { pause == nil ? pauseQueue(.user) : resume() }

    func pauseQueue(_ reason: Pause) {
        // A felhasználó szünetét automatikus ok nem írja felül.
        if pause == .user, reason != .user { return }
        pause = reason
        resumeWork?.cancel()
        for item in active where stopReason[item.id] == nil {
            stopReason[item.id] = .pause
            downloaders[item.id]?.cancel()
        }
        refreshStats()
    }

    func resume() {
        resumeWork?.cancel()
        pause = nil
        startPendingListings()
        pump()
        refreshStats()
    }

    private func wait(_ message: Message, _ delay: Double) {
        guard pause != .user else { return }
        pauseQueue(.waiting(message, until: Date().addingTimeInterval(delay)))
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                if case .waiting = self?.pause { self?.resume() }
            }
        }
        resumeWork = work
        // Valós idő szerint, hogy alvó gépnél se csússzon el.
        DispatchQueue.main.asyncAfter(wallDeadline: .now() + delay, execute: work)
    }

    private func networkChanged(_ ok: Bool) {
        online = ok
        if ok, pause == .offline { resume() }
    }

    func requeue(_ item: VideoItem) {
        guard !item.state.isActive, let job = item.job else { return }
        if case .done = item.state { archive.forget(item.videoID, folder: job.folder(for: item), job.quality) }
        item.progress = Progress()
        item.state = .queued
        if pause == .user || pause == .restored { resume() } else { pump() }
        scheduleSave()
    }

    func retryFailed(_ job: Job? = nil) {
        for j in job.map({ [$0] }) ?? jobs {
            requeueFailed(in: j)
            if case .failed = j.state { j.state = .listing(0) }
        }
        resume()
        scheduleSave()
    }

    func requeueFailed(in job: Job) {
        job.batch {
            for item in job.items { if case .failed = item.state { item.progress = Progress(); item.state = .queued } }
        }
    }

    func skip(_ item: VideoItem) {
        if let d = downloaders[item.id] {
            stopReason[item.id] = .skip
            d.cancel()
        } else if item.state == .queued {
            item.state = .skipped("Kihagyva.")
            if let job = item.job { cleanUp(job.workFolder(for: item)) }
        }
        scheduleSave()
    }

    /// Levétel a listáról; a már letöltött videók a mappában maradnak.
    func remove(_ job: Job) {
        listers.removeValue(forKey: job.id)?.cancel()
        jobs.removeAll { $0 === job }
        for item in active where item.job === job {
            stopReason[item.id] = .remove
            downloaders[item.id]?.cancel()
        }
        removeLeftovers(of: job)
        if !hasQueued, pause != nil { resumeWork?.cancel(); pause = nil }
        jobChanged()
        updateActivity()
    }

    /// A levett lista félkész letöltései. A korábbi futásból maradtakról csak a lemez tud, ezért ott keressük őket.
    private func removeLeftovers(of job: Job) {
        // Ugyanabba a mappába töltő másik lista még folytathatja őket.
        if job.kind != .video, jobs.contains(where: { $0.kind != .video && $0.folder == job.folder }) { return }
        var byFolder: [ChannelTab?: (parent: URL, names: Set<String>)] = [:]
        for item in job.items where !item.state.isActive {
            if byFolder[item.tab] == nil {
                let parent = job.workFolder(for: item).deletingLastPathComponent()
                byFolder[item.tab] = (parent, Set((try? FileManager.default.contentsOfDirectory(atPath: parent.path)) ?? []))
            }
            guard let (parent, names) = byFolder[item.tab], !names.isEmpty else { continue }
            let name = job.workFolderName(for: item)
            if names.contains(name) { cleanUp(parent.appendingPathComponent(name, isDirectory: true)) }
        }
    }

    func clearFinished() {
        for job in jobs where job.state == .ready && job.counts.remaining == 0 && job.counts.failed == 0 { remove(job) }
    }

    var canClear: Bool { jobs.contains { $0.state == .ready && $0.counts.remaining == 0 && $0.counts.failed == 0 } }

    // MARK: Mappa

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.message = tr("Válaszd ki, hová kerüljenek a letöltött videók")
        panel.prompt = tr("Kiválasztás")
        panel.directoryURL = FileManager.default.fileExists(atPath: folder.path) ? folder : folder.deletingLastPathComponent()
        if panel.runModal() == .OK, let url = panel.url { folder = url }
    }

    func openFolder(_ url: URL? = nil) {
        let target = url ?? folder
        if url == nil { try? FileManager.default.createDirectory(at: target, withIntermediateDirectories: true) }
        var u = target
        while !FileManager.default.fileExists(atPath: u.path), u.pathComponents.count > 1 { u.deleteLastPathComponent() }
        NSWorkspace.shared.open(u)
    }

    func reveal(_ item: VideoItem) {
        guard let file = item.file else { return }
        if FileManager.default.fileExists(atPath: file.path) {
            NSWorkspace.shared.activateFileViewerSelecting([file])
        } else {
            openFolder(file.deletingLastPathComponent())
        }
    }

    func play(_ item: VideoItem) {
        guard let file = item.file, FileManager.default.fileExists(atPath: file.path) else { return }
        if let player = Self.player(for: file) {
            NSWorkspace.shared.open([file], withApplicationAt: player, configuration: NSWorkspace.OpenConfiguration())
        } else {
            NSWorkspace.shared.open(file)
        }
    }

    /// Az .opus fájloknak ritkán van beállított lejátszója (gyakran egy átalakító program nyitná meg),
    /// ezért ezeknél ismert lejátszót keresünk. A többi formátumnál a rendszer beállítása érvényes: `nil`.
    static func player(for file: URL) -> URL? {
        guard file.pathExtension == "opus" else { return nil }
        // A QuickTime a macOS beépített Opus-támogatásával játssza le.
        return ["org.videolan.vlc", "com.colliderli.iina", "com.apple.QuickTimePlayerX"].lazy
            .compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }.first
    }

    func setDemo(jobs: [Job], active: [VideoItem]) {
        self.jobs = jobs
        self.active = active
        refreshStats()
    }

    // MARK: Összesítés

    /// Becslés a hátralévő mennyiségre. A kép és a hang mérete nagyságrenddel eltér, ezért külön számoljuk.
    struct Pace {
        /// Kb. 130 kbit/s: a YouTube hangsávja szinte mindig ennyi, így mért adat nélkül is becsülhető.
        static let typicalAudio = 16_000.0
        var perSecond: Double?
        var remaining = 0.0
        private var bytes = 0.0, seconds = 0.0

        init(perSecond: Double? = nil) { self.perSecond = perSecond }

        mutating func learn(_ size: Int64, _ duration: Double?) {
            guard size > 0, let duration, duration > 0 else { return }
            bytes += Double(size); seconds += duration
            perSecond = bytes / seconds
        }

        /// `nil`, ha van hátralévő, de még nincs mihez mérni.
        var estimate: Double? { remaining == 0 ? 0 : perSecond.map { $0 * remaining } }
    }

    func jobChanged() {
        refreshStats()
        scheduleSave()
    }

    func refreshStats() {
        var s = Stats()
        var video = Pace(), audio = Pace(perSecond: Pace.typicalAudio)
        for job in jobs {
            s.total += job.counts.total
            s.finished += job.counts.finished
            s.failed += job.counts.failed
            s.bytes += job.counts.bytes
            guard job.counts.remaining > 0 else { continue }
            for item in job.items where !item.state.isFinished && !item.state.isActive {
                // Ismeretlen hosszúság (Shorts): fél perccel számolunk.
                let d = item.duration.flatMap { $0 > 0 ? $0 : nil } ?? 30
                if job.quality.isAudio { audio.remaining += d } else { video.remaining += d }
            }
        }
        var activeFraction = 0.0, activeRemaining: Int64 = 0
        for item in active {
            s.speed += item.progress.speed
            s.bytes += item.progress.downloaded
            activeFraction += item.progress.fraction
            activeRemaining += max(0, item.progress.total - item.progress.downloaded)
            if item.job?.quality.isAudio == true { audio.learn(item.progress.total, item.duration) } else { video.learn(item.progress.total, item.duration) }
        }
        // A hátralévő mennyiség becslése: az eddigi videók átlagos bájt/másodperc arányából.
        // Az MP3 kimarad: a kész fájl mérete nem egyezik a letöltött mennyiséggel.
        for job in jobs where job.counts.remaining > 0 && job.quality != .audioMP3 {
            for item in job.items {
                guard case .done(_, let size) = item.state else { continue }
                if job.quality.isAudio { audio.learn(size, item.duration) } else { video.learn(size, item.duration) }
            }
        }
        s.fraction = s.total == 0 ? 0 : (Double(s.finished) + activeFraction) / Double(s.total)
        let hasRemaining = video.remaining > 0 || audio.remaining > 0
        if !hasRemaining {
            s.remainingBytes = active.isEmpty ? nil : activeRemaining
        } else if let v = video.estimate, let a = audio.estimate {
            s.remainingBytes = activeRemaining + Int64(v + a)
        }
        if s.speed > 0 { longSpeed = longSpeed > 0 ? longSpeed * 0.95 + s.speed * 0.05 : s.speed }
        if active.isEmpty { longSpeed = 0 }
        let pace = active.count == 1 && !hasRemaining ? s.speed : longSpeed
        if let r = s.remainingBytes, pace > 1000, !active.isEmpty { s.eta = Double(r) / pace }
        if freeCheckedFor != folder || Date().timeIntervalSince(freeCheckedAt) > 5 {
            free = AppPaths.freeSpace(at: folder)
            freeCheckedFor = folder
            freeCheckedAt = Date()
        }
        s.free = free
        if s != stats { live.value = s }
        let f = Flags(hasQueued: hasQueued, canClear: canClear, hasFailed: s.failed > 0)
        if f != flags { flags = f }
        updateBadge()
    }

    private func updateBadge() {
        guard persists else { return }
        let left = stats.total - stats.finished
        NSApp?.dockTile.badgeLabel = active.isEmpty || left == 0 ? nil : left == 1 ? Fmt.percent(stats.fraction * Double(stats.total) - Double(stats.finished)) : "\(left)"
    }

    /// Letöltés közben nem alszik el a gép, és fél másodpercenként frissül az összesítés.
    private func updateActivity() {
        let busy = !active.isEmpty || !listers.isEmpty
        if busy, activity == nil {
            activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: "YouTube download")
        } else if !busy, let a = activity {
            ProcessInfo.processInfo.endActivity(a)
            activity = nil
        }
        if busy, ticker == nil {
            let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.refreshStats() } }
            RunLoop.main.add(t, forMode: .common)
            ticker = t
        } else if !busy {
            ticker?.invalidate()
            ticker = nil
        }
        refreshStats()
    }

    // MARK: Mentés

    private func restoreQueue() {
        guard let saved = AppPaths.load(SavedQueue.self, from: AppPaths.state) else { return }
        jobs = saved.jobs.compactMap { $0.makeJob() }
        jobs.forEach { $0.model = self }
        if hasQueued { pause = .restored }
    }

    func scheduleSave() {
        guard saveWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                self?.saveWork = nil
                self?.saveNow()
            }
        }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }

    private let disk = DispatchQueue(label: "hu.szotyi.youtubedownloader.mentes", qos: .utility)

    /// A pillanatkép a fő szálon készül, a kódolás és a kiírás a háttérben, sorrendben.
    func saveNow() {
        let records = archive.takeChanges()
        let queue = SavedQueue(jobs: jobs.map(SavedQueue.Entry.init))
        disk.async {
            if let records, let data = try? JSONEncoder().encode(records) { try? data.write(to: AppPaths.archive, options: .atomic) }
            if let data = try? JSONEncoder().encode(queue) { try? data.write(to: AppPaths.state, options: .atomic) }
        }
    }

    func shutdown() {
        saveWork?.cancel()
        downloaders.values.forEach { $0.cancelNow() }
        listers.values.forEach { $0.cancelNow() }
        saveNow()
        disk.sync {}
    }
}
