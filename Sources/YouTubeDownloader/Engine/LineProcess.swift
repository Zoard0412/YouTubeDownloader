import Foundation

/// Külső program futtatása soronkénti kimenet-feldolgozással.
final class LineProcess: @unchecked Sendable {
    enum Stream { case out, err }

    private let process = Process()
    private let queue = DispatchQueue(label: "hu.szotyi.youtubedownloader.process")
    private var buffers: [Data] = [Data(), Data()]
    private var openPipes = 2
    private var exited = false
    private var finished = false
    private var launched = false
    private var stopRequested = false
    private var completion: ((Int32) -> Void)?

    /// Lefuttatja a programot, és a kilépési kódot adja vissza (‑1: el sem indult).
    /// Az `onLine` egy háttérsoron, sorrendben hívódik.
    func run(_ executable: URL, _ arguments: [String], environment: [String: String],
             onLine: @escaping (Stream, String) -> Void) async -> Int32 {
        await withCheckedContinuation { (cont: CheckedContinuation<Int32, Never>) in
            queue.async { [self] in
                completion = { cont.resume(returning: $0) }
                if stopRequested { finish(); return }
                let pipes = [Pipe(), Pipe()]
                process.executableURL = executable
                process.arguments = arguments
                process.environment = environment
                process.standardInput = FileHandle.nullDevice
                process.standardOutput = pipes[0]
                process.standardError = pipes[1]
                for (i, pipe) in pipes.enumerated() {
                    pipe.fileHandleForReading.readabilityHandler = { [self] handle in
                        let data = handle.availableData
                        if data.isEmpty { handle.readabilityHandler = nil }
                        queue.async { self.receive(data, i, onLine) }
                    }
                }
                process.terminationHandler = { [self] _ in
                    queue.async {
                        self.exited = true
                        if self.openPipes == 0 { self.finish() }
                    }
                    // Ha egy ottmaradt alfolyamat nyitva tartaná a csövet, nem várunk rá örökké.
                    queue.asyncAfter(deadline: .now() + 3) { self.finish() }
                }
                do {
                    try process.run()
                    launched = true
                } catch {
                    pipes.forEach { $0.fileHandleForReading.readabilityHandler = nil }
                    onLine(.err, "ERROR: nem indítható: \(error.localizedDescription)")
                    finish()
                }
            }
        }
    }

    private func receive(_ data: Data, _ i: Int, _ onLine: (Stream, String) -> Void) {
        guard !finished else { return }
        let stream: Stream = i == 0 ? .out : .err
        if data.isEmpty {
            if !buffers[i].isEmpty { onLine(stream, String(decoding: buffers[i], as: UTF8.self)) }
            buffers[i] = Data()
            openPipes -= 1
            if openPipes == 0, exited { finish() }
            return
        }
        buffers[i].append(data)
        let all = buffers[i]
        var start = all.startIndex
        while let nl = all[start...].firstIndex(where: { $0 == 10 || $0 == 13 }) {
            if nl > start { onLine(stream, String(decoding: all[start..<nl], as: UTF8.self)) }
            start = all.index(after: nl)
        }
        if start > all.startIndex { buffers[i] = Data(all[start...]) }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        completion?(launched ? process.terminationStatus : -1)
        completion = nil
        // A kezelők önmagunkra hivatkoznak; enélkül minden letöltés után bent maradna egy példány.
        process.terminationHandler = nil
        for pipe in [process.standardOutput, process.standardError] { (pipe as? Pipe)?.fileHandleForReading.readabilityHandler = nil }
    }

    /// Leállítás az alfolyamatokkal (ffmpeg) együtt; a félkész fájlok megmaradnak a folytatáshoz.
    func stop() {
        queue.async { [self] in
            stopRequested = true
            guard launched, process.isRunning else { return }
            let pid = process.processIdentifier
            let children = Self.children(of: pid)
            kill(pid, SIGTERM)
            children.forEach { kill($0, SIGTERM) }
            queue.asyncAfter(deadline: .now() + 4) { [self] in
                if process.isRunning { kill(pid, SIGKILL) }
            }
        }
    }

    /// Azonnali leállítás kilépéskor.
    func stopNow() {
        queue.sync {
            stopRequested = true
            guard launched, process.isRunning else { return }
            let pid = process.processIdentifier
            for child in Self.children(of: pid) { kill(child, SIGTERM) }
            kill(pid, SIGTERM)
        }
    }

    private static func children(of pid: pid_t) -> [pid_t] {
        var pids = [pid_t](repeating: 0, count: 64)
        let n = proc_listchildpids(pid, &pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        return n > 0 ? pids.prefix(Int(n)).filter { $0 > 0 } : []
    }
}
