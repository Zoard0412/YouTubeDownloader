import AppKit
import SwiftUI

/// Diagnosztika parancssorból (a felület képernyőfelvétel nélküli ellenőrzéséhez is).
enum CLI {
    static func handles(_ args: [String]) -> Bool {
        ["--selftest", "--bench", "--player", "--render-preview", "--run", "--list", "--update-engine", "--help"].contains(args.first ?? "")
    }

    static func run(_ args: [String]) {
        setvbuf(stdout, nil, _IOLBF, 0)
        MainActor.assumeIsolated {
            switch args[0] {
            case "--selftest": SelfTest.run()
            case "--bench": Bench.run(Array(args.dropFirst()))
            case "--player": print(args.dropFirst().first.flatMap { AppModel.player(for: URL(fileURLWithPath: $0))?.lastPathComponent } ?? "a rendszer alapértelmezettje")
            case "--render-preview": Preview.run(Array(args.dropFirst()))
            case "--run": Headless.run(Array(args.dropFirst()))
            case "--update-engine": Headless.updateEngine()
            case "--list": Headless.list(args.dropFirst().first ?? "")
            default:
                print("""
                --selftest                          egységtesztek (hálózat nélkül)
                --bench [videók száma]              teljesítménymérés nagy csatornával
                --player <fájl>                     melyik program játssza le
                --list <link>                       lista vagy csatorna tartalmának felsorolása
                --run <link>… --out <mappa> [--quality best|p2160|p1440|p1080|p720|compatible|audioBest|audioM4A|audioMP3] [--parallel N] [--max N] [--stop-after mp] [--stop-at 0.3 [--stop-id azonosító]]
                                                    letöltés a teljes sorkezelővel, felület nélkül
                --render-preview <mappa> [--demo] [--dark] [--lang hu|en|…|system] [--settings] [--live-switch] [--lang-switch] [--size SZxM] [--name név] [--run <link> --out <mappa> [--shot-at 0.4]]
                Környezet: YTD_DATA=<mappa> (külön adatmappa), YTD_ENGINE=<program> (másik motor)
                """)
            }
        }
        exit(SelfTest.failures > 0 ? 1 : 0)
    }

    static func option(_ name: String, _ args: [String]) -> String? {
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    /// A fő szál futtatása, amíg a feltétel nem teljesül.
    @MainActor
    @discardableResult
    static func wait(_ seconds: Double, until done: () -> Bool) -> Bool {
        let limit = Date().addingTimeInterval(seconds)
        while Date() < limit {
            if done() { return true }
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        return done()
    }
}

@MainActor
enum Headless {
    static func prepare(_ args: [String]) -> AppModel {
        if ProcessInfo.processInfo.environment["YTD_DATA"] == nil {
            print("Add meg a YTD_DATA mappát, hogy a teszt ne nyúljon a valódi letöltési sorhoz."); exit(2)
        }
        let model = AppModel.shared
        model.persists = false
        // A tesztek kimenete a gép nyelvétől független; „--lang system” a valódi felismerést mutatja.
        let lang = CLI.option("--lang", args) ?? "hu"
        model.language = lang == "system" ? nil : Language(rawValue: lang) ?? .hu
        if let out = CLI.option("--out", args) { model.folder = URL(fileURLWithPath: out, isDirectory: true) }
        let quality = CLI.option("--quality", args).flatMap(Quality.init) ?? .best
        model.quality = quality.isAudio ? .best : quality
        model.audioOnly = quality.isAudio
        model.audioQuality = quality.isAudio ? quality : .audioBest
        // A felhasználó saját beállításai se befolyásolják az eredményt.
        model.includeShorts = true
        model.includeStreams = true
        model.parallel = CLI.option("--parallel", args).flatMap(Int.init) ?? 1
        if let v = CLI.option("--blocked-delay", args).flatMap(Double.init) { model.blockedDelay = v }
        if args.contains("--fast") { model.gap = 0...0.1; model.retryDelays = [0.2, 0.2] }
        model.launch(restore: args.contains("--restore") || args.contains("--restore-remove"), checkUpdates: false)
        CLI.wait(30) { model.engine != .searching }
        return model
    }

    /// Motorfrissítés kipróbálása; YTD_RELEASE_API=file://… esetén hálózat nélkül, mintakiadással.
    static func updateEngine() {
        let model = prepare([])
        print("előtte: \(model.tools?.version ?? "–")")
        model.installEngine()
        CLI.wait(300) { model.update != .installing }
        CLI.wait(0.5) { false }
        print("eredmény: \(model.update)\nutána: \(model.tools?.version ?? "–"), saját példány: \(model.tools?.managed ?? false)")
    }

    static func list(_ text: String) {
        guard case .success(let link) = Link.parse(text) else { print("érvénytelen link"); return }
        var finished = false
        Task {
            guard let tools = await Tools.locate() else { print("nincs motor"); finished = true; return }
            let start = Date()
            let r = await Lister().list(link, tabs: ChannelTab.allCases, tools: tools) { _ in }
            switch r {
            case .success(let l):
                print("\(l.title ?? "?"): \(l.videos.count) videó, \(String(format: "%.1f", Date().timeIntervalSince(start))) mp")
                for tab in [nil] + ChannelTab.allCases.map(Optional.some) {
                    let v = l.videos.filter { $0.tab == tab }
                    if !v.isEmpty { print("  \(tab?.title.text ?? "lista"): \(v.count), nem elérhető: \(v.filter { $0.unavailable != nil }.count)") }
                }
                for v in l.videos.prefix(5) { print("  \(v.index). \(v.id) \(v.title) \(v.duration.map(Fmt.clock) ?? "?") \(v.unavailable?.text ?? "")") }
            case .failure(let e): print("HIBA (\(e.kind)): \(e.message)\n\(e.detail)")
            case nil: print("megszakítva")
            }
            finished = true
        }
        CLI.wait(900) { finished }
    }

    static func run(_ args: [String]) {
        let model = prepare(args)
        let options: Set<String> = ["--out", "--quality", "--parallel", "--max", "--stop-after", "--blocked-delay", "--lang", "--stop-at", "--stop-id"]
        var links: [String] = [], i = 0
        while i < args.count {
            if options.contains(args[i]) { i += 2; continue }
            if !args[i].hasPrefix("--") { links.append(args[i]) }
            i += 1
        }
        if args.contains("--restore"), model.pause == .restored { print("visszatöltve: \(model.stats.finished) / \(model.stats.total)"); model.resume() }
        if args.contains("--restore-remove") {
            for job in model.jobs { model.remove(job) }
            print("levéve, maradt: \(model.jobs.count)")
        }
        for l in links { model.submit(text: l); if let e = model.linkError { print("link: \(e.text)") } }
        let maxDone = CLI.option("--max", args).flatMap(Int.init) ?? .max
        let stopAt = CLI.option("--stop-after", args).flatMap(Double.init).map { Date().addingTimeInterval($0) }
        let stopID = CLI.option("--stop-id", args)
        let stopFraction = CLI.option("--stop-at", args).flatMap(Double.init)
        var last = "", lastPause: AppModel.Pause?
        CLI.wait(3600) {
            for item in model.active {
                let p = item.progress
                let line = "\(Fmt.percent(p.fraction))  \(Fmt.bytes(p.downloaded)) / \(p.totalIsEstimate ? "kb. " : "")\(Fmt.bytes(p.total))  \(Fmt.speed(p.speed))  \(p.eta.map(Fmt.duration) ?? "–")  \(p.phase)  \(item.title)"
                if line != last { print(line); last = line }
            }
            if model.pause != lastPause { lastPause = model.pause; print("szünet: \(String(describing: lastPause))") }
            if let stopAt, Date() > stopAt { return true }
            if let f = stopFraction, model.active.contains(where: { $0.progress.fraction >= f && (stopID == nil || $0.videoID == stopID) }) { return true }
            if model.jobs.reduce(0, { $0 + $1.counts.done }) >= maxDone { return true }
            if case .problem = model.pause { return model.active.isEmpty }
            return !model.hasQueued && model.active.isEmpty
        }
        if stopAt != nil || stopFraction != nil || maxDone != .max {
            model.pauseQueue(.user)
            CLI.wait(10) { model.active.isEmpty }
        }
        let s = model.stats
        print("ÖSSZESEN \(s.finished) / \(s.total), hibás \(s.failed), \(Fmt.bytes(s.bytes))")
        for job in model.jobs {
            print("[\(job.kind)] \(job.title) – \(job.state) – \(job.counts)")
            for item in job.items.prefix(60) where item.state != .queued || item.progress.fraction > 0 {
                print("  \(item.state)  \(Fmt.percent(item.progress.fraction))  \(item.formatText)  \(item.title)")
            }
        }
        model.shutdown()
    }
}

/// A felület kirajzolása PNG-be, képernyőn kívüli ablakból.
@MainActor
enum Preview {
    static func run(_ args: [String]) {
        guard let out = args.first else { print("hiányzó mappa"); return }
        let dir = URL(fileURLWithPath: out)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dark = args.contains("--dark")
        let size = (CLI.option("--size", args) ?? "980x700").split(separator: "x").compactMap { Double($0) }
        let name = CLI.option("--name", args) ?? "preview"

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let model = Headless.prepare(args)
        if args.contains("--demo") { model.loadDemo() }
        if args.contains("--error") { model.submit(text: "https://vimeo.com/123") }

        let settings = args.contains("--settings")
        let root = settings ? AnyView(SettingsPopover().environmentObject(model)) : AnyView(ContentView().environmentObject(model))
        let host = NSHostingView(rootView: root)
        host.frame = NSRect(x: 0, y: 0, width: settings ? 400 : size[0], height: settings ? 520 : size[1])
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.setFrameOrigin(NSPoint(x: -20000, y: -20000))
        window.orderFront(nil)

        func shoot(_ n: String) {
            host.layoutSubtreeIfNeeded()
            guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
            host.cacheDisplay(in: host.bounds, to: rep)
            let url = dir.appendingPathComponent(n + ".png")
            try? rep.representation(using: .png, properties: [:])?.write(to: url)
            print("mentve: \(url.path)")
        }

        if args.contains("--live-switch") {
            // Ugyanaz a nyitott ablak módváltás közben; kényszerített mód nélkül a rendszert kell követnie.
            func mode() -> String { window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? "sötét" : "világos" }
            app.appearance = nil
            CLI.wait(3) { false }
            let system = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark" ? "sötét" : "világos"
            print("rendszer: \(system), app: \(mode())")
            for (n, a) in [("vilagos", NSAppearance.Name.aqua), ("sotet", .darkAqua), ("vissza", .aqua)] {
                app.appearance = NSAppearance(named: a)
                CLI.wait(0.6) { false }
                print("\(n): \(mode())")
                shoot("valtas-" + n)
            }
            return
        }

        if args.contains("--lang-switch") {
            // Ugyanaz a nyitott ablak nyelvváltás közben.
            CLI.wait(4) { false }
            for (n, l) in [("hu", Language.hu), ("en", .en), ("de", .de), ("vissza", .hu)] {
                model.language = l
                CLI.wait(0.6) { false }
                shoot("\(name)-\(n)")
            }
            return
        }

        if let link = CLI.option("--run", args) {
            model.submit(text: link)
            let at = CLI.option("--shot-at", args).flatMap(Double.init) ?? 0.4
            CLI.wait(600) { model.active.contains { $0.progress.fraction >= at && $0.progress.phase != .finishing } || !model.hasQueued }
            shoot(name + "-kozben")
            CLI.wait(600) { !model.hasQueued && model.active.isEmpty }
        }
        CLI.wait(args.contains("--demo") ? 4 : 1.5) { false }
        shoot(name)
        if args.contains("--run") { model.shutdown() }
    }
}

extension AppModel {
    /// Mintaadatok az előnézethez; valódi letöltés nélkül mutatja az összes állapotot.
    func loadDemo() {
        func item(_ id: String, _ title: String, _ d: Double, _ i: Int, _ tab: ChannelTab?, _ s: VideoItem.State, _ f: String = "") -> VideoItem {
            let v = VideoItem(videoID: id, title: title, duration: d, index: i, tab: tab, state: s)
            v.formatText = f
            v.channel = "Blender Studio"
            return v
        }
        let single = Job(kind: .video, link: .video(id: "aqz-KE-bpKQ"), baseFolder: folder, quality: .best, title: "Big Buck Bunny", state: .ready)
        single.setItems([item("aqz-KE-bpKQ", "Big Buck Bunny 60fps 4K - Official Blender Foundation Short Film", 635, 0, nil,
                              .done(file: "/tmp/x.mkv", size: 1_480_000_000), "2160p60 · VP9 / Opus")])
        let sound = Job(kind: .video, link: .video(id: "S9K0c4mFcq8"), baseFolder: folder, quality: .audioM4A, title: "Western Heavy Metal", state: .ready)
        sound.setItems([item("S9K0c4mFcq8", "Western Heavy Metal - Blender Studio Log 34", 631, 0, nil, .done(file: "/tmp/x.m4a", size: 10_200_000), "AAC")])
        let list = Job(kind: .playlist, link: .playlist(id: "PLdemo"), baseFolder: folder, quality: .best, title: "Blender Open Movies", state: .ready)
        let current = item("d1cjv4So_Ys", "Bowie Unleashed: Blender Clay Pencil Animation Breakdown", 36, 3, nil, .downloading, "2160p60 HDR · VP9 / Opus")
        list.setItems([
            item("S9K0c4mFcq8", "Western Heavy Metal - Blender Studio Log 34", 631, 1, nil, .done(file: "/tmp/y.mkv", size: 312_000_000), "1080p · VP9 / Opus"),
            item("T6rIuMKYxww", "SINGULARITY Premiere Party", 4488, 2, nil, .failed("Megszakadt a kapcsolat a YouTube-bal.")),
            current,
            item("7eRlX4b3HEU", "DOGWALK Release Party", 3842, 4, nil, .queued),
            item("p59IPsbyJ_k", "New in: Mastering Facial Animation Training", 48, 5, nil, .skipped("Csak a csatorna támogató tagjai nézhetik meg.")),
        ])
        let channel = Job(kind: .channel, link: .channel(path: "@BlenderStudio", tab: nil), baseFolder: folder, quality: .best, title: "Blender Studio", state: .ready)
        channel.setItems((1...412).map { item("SZ3PLC6Q8Ao", "Videó \($0)", 420, $0, .videos, $0 < 35 ? .done(file: "/tmp/z\($0).mkv", size: 240_000_000) : .queued) })
        channel.expanded = false
        let listing = Job(kind: .channel, link: .channel(path: "@demo", tab: nil), baseFolder: folder, quality: .p1080, title: "Csatorna", state: .listing(180))
        current.progress = Progress(phase: .video, fraction: 0.63, downloaded: 421_000_000, total: 669_040_000, totalIsEstimate: true, speed: 8_240_000, eta: 31)
        setDemo(jobs: [listing, sound, channel, list, single], active: [current])
    }
}
