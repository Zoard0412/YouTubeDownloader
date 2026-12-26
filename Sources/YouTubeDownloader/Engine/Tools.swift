import Foundation
import CryptoKit

/// A letöltéshez használt külső programok helye.
struct Tools: Equatable {
    var ytdlp: URL
    var version: String
    /// Az app által letöltött (nem a Homebrew-s) példány.
    var managed: Bool
    var ffmpegFolder: URL?
    var jsRuntime: String?

    static let searchFolders = ["/opt/homebrew/bin", "/usr/local/bin", "/opt/local/bin"]

    static var environment: [String: String] {
        let old = ProcessInfo.processInfo.environment
        var env: [String: String] = [
            "PATH": (searchFolders + ["/usr/bin", "/bin", "/usr/sbin", "/sbin"]).joined(separator: ":"),
            "HOME": NSHomeDirectory(),
            "LANG": "en_US.UTF-8", "LC_ALL": "en_US.UTF-8",
            "PYTHONUTF8": "1", "PYTHONUNBUFFERED": "1",
        ]
        for key in ["TMPDIR", "USER", "LOGNAME", "http_proxy", "https_proxy", "all_proxy", "no_proxy"] { env[key] = old[key] }
        for (key, value) in old where key.hasPrefix("FAKE_") { env[key] = value }
        return env
    }

    static func find(_ name: String) -> URL? {
        searchFolders.map { URL(fileURLWithPath: $0).appendingPathComponent(name) }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    /// Az app által telepített példányok. Verziónként külön mappában vannak, mert frissítéskor a régi még futhat.
    static var managedEngines: [URL] {
        let folders = (try? FileManager.default.contentsOfDirectory(at: AppPaths.engine, includingPropertiesForKeys: nil)) ?? []
        return folders.filter { $0.lastPathComponent.hasPrefix("yt-dlp") }.map { $0.appendingPathComponent("yt-dlp_macos") }
            .filter { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    /// A leváltott példányok törlése. Csak indításkor hívható, amikor még semmi sem futhat belőlük.
    static func removeOldEngines(keeping tools: Tools) {
        guard tools.managed else { return }
        for url in managedEngines where url.standardizedFileURL != tools.ytdlp.standardizedFileURL {
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }
    }

    static func version(of url: URL) async -> String? {
        final class Box: @unchecked Sendable { var lines: [String] = [] }
        let box = Box()
        let code = await LineProcess().run(url, ["--ignore-config", "--version"], environment: environment) { s, line in
            if s == .out { box.lines.append(line) }
        }
        guard code == 0, let v = box.lines.first?.trimmingCharacters(in: .whitespaces), v.first?.isNumber == true else { return nil }
        return v
    }

    /// Az elérhető motorok közül a legfrissebb.
    static func locate() async -> Tools? {
        var candidates: [(URL, Bool)] = []
        if let custom = ProcessInfo.processInfo.environment["YTD_ENGINE"], !custom.isEmpty {
            candidates = [(URL(fileURLWithPath: custom), false)]
        } else {
            candidates = managedEngines.map { ($0, true) }
            if let brew = find("yt-dlp") { candidates.append((brew, false)) }
        }
        // A verzió lekérdezése példányonként akár egy másodperc, ezért egyszerre kérdezzük mindet.
        let found = await withTaskGroup(of: (Int, Tools)?.self) { group in
            for (i, c) in candidates.enumerated() {
                group.addTask {
                    await version(of: c.0).map { (i, Tools(ytdlp: c.0, version: $0, managed: c.1, ffmpegFolder: nil, jsRuntime: nil)) }
                }
            }
            var all: [(Int, Tools)] = []
            for await t in group { if let t { all.append(t) } }
            return all.sorted { $0.0 < $1.0 }.map(\.1)
        }
        var best: Tools?
        for t in found where best == nil || isNewer(t.version, than: best!.version) { best = t }
        if find("ffprobe") != nil { best?.ffmpegFolder = find("ffmpeg")?.deletingLastPathComponent() }
        if let deno = find("deno") {
            best?.jsRuntime = "deno:" + deno.path
        } else if let node = find("node") {
            best?.jsRuntime = "node:" + node.path
        }
        return best
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}

/// A letöltőmotor (yt-dlp) frissítése a hivatalos GitHub-kiadásból, ellenőrzőösszeggel.
/// A YouTube gyakran változik, ezért a motornak frissnek kell lennie.
enum EngineUpdater {
    struct Release { var version: String; var archive: URL; var sums: URL; var size: Int64 }

    enum UpdateError: Error {
        case network(String), badRelease, checksum, broken

        var message: Message {
            switch self {
            case .network(let m): return "Nem érhető el a frissítési kiszolgáló (\(m))."
            case .badRelease: return "A kiadásban nem találom a macOS-es csomagot."
            case .checksum: return "A letöltött csomag ellenőrzőösszege nem egyezik, ezért nem telepítettem."
            case .broken: return "A letöltött motor nem indul el, maradt a régi."
            }
        }
    }

    static let archiveName = "yt-dlp_macos.zip"

    private static var api: URL {
        URL(string: ProcessInfo.processInfo.environment["YTD_RELEASE_API"]
            ?? "https://api.github.com/repos/yt-dlp/yt-dlp/releases/latest")!
    }

    static func latest() async throws -> Release {
        var request = URLRequest(url: api, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let data = try await fetch(request)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String, let assets = json["assets"] as? [[String: Any]] else { throw UpdateError.badRelease }
        func asset(_ name: String) -> (URL, Int64)? {
            guard let a = assets.first(where: { $0["name"] as? String == name }),
                  let s = a["browser_download_url"] as? String, let url = URL(string: s) else { return nil }
            return (url, (a["size"] as? NSNumber)?.int64Value ?? 0)
        }
        // A verzió mappanév is lesz, ezért csak szám és pont lehet benne.
        guard !tag.isEmpty, tag.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") }), tag.first != "." else { throw UpdateError.badRelease }
        guard let zip = asset(archiveName), let sums = asset("SHA2-256SUMS") else { throw UpdateError.badRelease }
        return Release(version: tag, archive: zip.0, sums: sums.0, size: zip.1)
    }

    static func install(_ release: Release) async throws {
        let fm = FileManager.default
        let sums = String(decoding: try await fetch(URLRequest(url: release.sums, timeoutInterval: 30)), as: UTF8.self)
        guard let expected = sums.split(whereSeparator: \.isNewline)
            .map({ $0.split(separator: " ", omittingEmptySubsequences: true) })
            .first(where: { $0.count == 2 && $0[1] == archiveName })?[0].lowercased() else { throw UpdateError.badRelease }
        let data = try await fetch(URLRequest(url: release.archive, timeoutInterval: 300))
        let actual = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard actual == expected else { throw UpdateError.checksum }

        try fm.createDirectory(at: AppPaths.engine, withIntermediateDirectories: true)
        let staging = AppPaths.engine.appendingPathComponent("uj-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: staging) }
        let zip = staging.appendingPathComponent(archiveName)
        try data.write(to: zip)
        let unpacked = staging.appendingPathComponent("yt-dlp", isDirectory: true)
        let code = await LineProcess().run(URL(fileURLWithPath: "/usr/bin/ditto"), ["-x", "-k", zip.path, unpacked.path],
                                           environment: Tools.environment) { _, _ in }
        let binary = unpacked.appendingPathComponent("yt-dlp_macos")
        guard code == 0, fm.fileExists(atPath: binary.path) else { throw UpdateError.badRelease }
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: binary.path)
        guard await Tools.version(of: binary) != nil else { throw UpdateError.broken }
        let target = AppPaths.engine.appendingPathComponent("yt-dlp-" + release.version, isDirectory: true)
        if fm.fileExists(atPath: target.path) {
            _ = try fm.replaceItemAt(target, withItemAt: unpacked)
        } else {
            try fm.moveItem(at: unpacked, to: target)
        }
    }

    private static func fetch(_ request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw UpdateError.network("HTTP \(http.statusCode)")
            }
            return data
        } catch let e as UpdateError {
            throw e
        } catch {
            throw UpdateError.network(error.localizedDescription)
        }
    }
}
