import Foundation

/// Egyetlen videó letöltése a megadott munkamappába.
final class Downloader: @unchecked Sendable {
    enum Outcome {
        case finished(URL, VideoInfo?)
        case failed(EngineError)
        case cancelled
    }

    enum Event {
        case info(VideoInfo, Progress)
        case progress(Progress)
    }

    private let lock = NSLock()
    private var process: LineProcess?
    private var cancelled = false

    var isCancelled: Bool {
        lock.lock(); defer { lock.unlock() }
        return cancelled
    }

    func cancel() {
        lock.lock(); defer { lock.unlock() }
        cancelled = true
        process?.stop()
    }

    func cancelNow() {
        lock.lock(); defer { lock.unlock() }
        cancelled = true
        process?.stopNow()
    }

    private func begin() -> LineProcess? {
        lock.lock(); defer { lock.unlock() }
        guard !cancelled else { return nil }
        let p = LineProcess()
        process = p
        return p
    }

    static func arguments(id: String, workFolder: URL, quality: Quality, tools: Tools) -> [String] {
        var a = ["--ignore-config", "--no-update", "--no-playlist", "--no-warnings", "--no-mtime",
                 "--retries", "10", "--fragment-retries", "10", "--socket-timeout", "20", "--concurrent-fragments", "4",
                 "--embed-metadata", "--embed-chapters",
                 "--match-filters", "live_status!=?is_live & live_status!=?is_upcoming & live_status!=?post_live"]
        a += quality.arguments
        a += ProgressTracker.arguments
        if let js = tools.jsRuntime { a += ["--js-runtimes", js] }
        if let ff = tools.ffmpegFolder { a += ["--ffmpeg-location", ff.path] }
        // Az azonosító a munkafájl neve; a végleges, szép nevet az app adja a kész fájlnak.
        a += ["-P", workFolder.path, "-o", "%(id)s.%(ext)s", "--", "https://www.youtube.com/watch?v=" + id]
        return a
    }

    func run(id: String, workFolder: URL, quality: Quality, tools: Tools, onEvent: @escaping @Sendable (Event) -> Void) async -> Outcome {
        final class Box: @unchecked Sendable {
            var tracker = ProgressTracker(); var errors: [String] = []; var filtered = false; var full: EngineError?
        }
        let box = Box()
        do {
            try FileManager.default.createDirectory(at: workFolder, withIntermediateDirectories: true)
        } catch {
            return .failed(EngineError(.folderMissing, "Nem tudok írni a letöltési mappába.", detail: error.localizedDescription))
        }
        guard let process = begin() else { return .cancelled }
        let args = Self.arguments(id: id, workFolder: workFolder, quality: quality, tools: tools)
        let code = await process.run(tools.ytdlp, args, environment: Tools.environment) { stream, line in
            if line.hasPrefix("ERROR:") { box.errors.append(line); return }
            guard stream == .out else { return }
            if line.contains("does not pass filter") { box.filtered = true; return }
            switch box.tracker.consume(line) {
            case .info:
                guard let info = box.tracker.info else { return }
                if box.full == nil, let e = Self.checkSpace(box.tracker.progress.total, workFolder) {
                    box.full = e
                    process.stop()
                }
                onEvent(.info(info, box.tracker.progress))
            case .progress: onEvent(.progress(box.tracker.progress))
            case .none, .done: break
            }
        }
        if let full = box.full { return .failed(full) }
        if code == 0, let path = box.tracker.finalPath, FileManager.default.fileExists(atPath: path) {
            return .finished(URL(fileURLWithPath: path), box.tracker.info)
        }
        if isCancelled { return .cancelled }
        if box.filtered { return .failed(EngineError(.skipped, "Most zajló vagy még fel nem dolgozott élő adás – később tölthető le.")) }
        return .failed(EngineError.classify(box.errors))
    }

    /// Összefűzéskor a külön sávok és a kész fájl egyszerre vannak a lemezen, ezért kétszeres hely kell.
    private static func checkSpace(_ size: Int64, _ folder: URL) -> EngineError? {
        guard size > 0, let free = AppPaths.freeSpace(at: folder) else { return nil }
        let have = (FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey])?.allObjects as? [URL] ?? [])
            .reduce(Int64(0)) { $0 + Int64((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
        let needed = size * 2 + 500_000_000 - have
        guard needed > free else { return nil }
        return EngineError(.diskFull, "Nincs elég hely: a következő videóhoz kb. \(Fmt.bytes(needed)) kellene, szabad \(Fmt.bytes(free)).")
    }
}
