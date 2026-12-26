import AppKit
import SwiftUI

/// Teljesítménymérés nagy csatornával: --bench [videók száma]. Hálózatot és letöltést nem használ.
@MainActor
enum Bench {
    private static func ms(_ n: Int = 1, _ body: () -> Void) -> Double {
        let start = DispatchTime.now().uptimeNanoseconds
        for _ in 0..<n { body() }
        return Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6 / Double(n)
    }

    /// Végrehajtott utasítások (millió). A CPU-százalékkal szemben nem függ attól, melyik magra kerül a program.
    private static func instructions() -> Double {
        var info = rusage_info_v4()
        _ = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0) }
        }
        return Double(info.ri_instructions) / 1e6
    }

    static func footprint() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        _ = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return Double(info.phys_footprint) / 1e6
    }

    static func run(_ args: [String]) {
        let n = args.first.flatMap(Int.init) ?? 5000
        NSApplication.shared.setActivationPolicy(.accessory)
        let model = Headless.prepare(args)
        let job = Job(kind: .channel, link: .channel(path: "@bench", tab: nil), baseFolder: model.folder, quality: .best, title: "Bench", state: .ready)
        job.model = model
        let items = (1...n).map { i in
            VideoItem(videoID: String(format: "bench%06d", i), title: "Videó \(i) – hosszabb cím a valósághű méréshez", duration: 600, index: i, tab: .videos,
                      state: i % 3 == 0 ? .done(file: "/tmp/\(i).mkv", size: 200_000_000) : i % 5 == 0 ? .failed("Privát videó.") : .queued)
        }
        job.setItems(items)
        let current = items[0]
        current.state = .downloading
        model.setDemo(jobs: [job], active: [current])

        print("\(n) videó")
        print(String(format: "összesítés:            %8.2f ms", ms(50) { model.refreshStats() }))
        print(String(format: "mentés (fő szál):      %8.2f ms", ms(5) { model.saveNow() }))
        let failed = items.filter { if case .failed = $0.state { return true } else { return false } }
        print(String(format: "%5d hibás újra:      %8.2f ms", failed.count, ms { model.requeueFailed(in: job) }))

        let host = NSHostingView(rootView: ContentView().environmentObject(model))
        host.frame = NSRect(x: 0, y: 0, width: 980, height: 700)
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.setFrameOrigin(NSPoint(x: -20000, y: -20000))
        print(String(format: "ablak első kirajzolása:%8.2f ms", ms { window.orderFront(nil); host.layoutSubtreeIfNeeded(); host.display() }))
        CLI.wait(1.5) { false }

        // Letöltés közbeni terhelés: másodpercenként 4 folyamatjelzés és 2 összesítés, mint élesben.
        let seconds = 8.0, before = instructions(), start = Date()
        var tick = 0
        while Date().timeIntervalSince(start) < seconds {
            tick += 1
            let f = Double(tick) / 40
            current.progress = Progress(phase: .video, fraction: min(1, f), downloaded: Int64(f * 5e8), total: 500_000_000, speed: 8e6 + Double(tick % 7) * 1e5, eta: 60 - f)
            if tick % 2 == 0 { model.refreshStats() }
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.25))
        }
        print(String(format: "letöltés közben:       %8.0f millió utasítás/mp", (instructions() - before) / Date().timeIntervalSince(start)))
        print(String(format: "memória:               %8.0f MB", footprint()))
    }
}
