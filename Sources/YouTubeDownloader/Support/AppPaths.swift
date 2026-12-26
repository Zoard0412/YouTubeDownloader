import Foundation

enum AppPaths {
    /// Teszteléskor (YTD_DATA) semmi sem nyúl a felhasználó beállításaihoz és mappáihoz.
    static let isTest = ProcessInfo.processInfo.environment["YTD_DATA"].map { !$0.isEmpty } ?? false
    static let defaults: UserDefaults = isTest ? UserDefaults(suiteName: "hu.szotyi.youtubedownloader.teszt")! : .standard

    /// Az app saját adatai. A YTD_DATA környezeti változóval a tesztek külön mappát kapnak.
    static let data: URL = {
        let url: URL
        if let custom = ProcessInfo.processInfo.environment["YTD_DATA"], !custom.isEmpty {
            url = URL(fileURLWithPath: custom, isDirectory: true)
        } else {
            url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("YouTubeDownloader", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    static var state: URL { data.appendingPathComponent("queue.json") }
    static var archive: URL { data.appendingPathComponent("archive.json") }
    static var engine: URL { data.appendingPathComponent("engine", isDirectory: true) }

    static let defaultFolder = isTest ? data.appendingPathComponent("letoltesek", isDirectory: true) : FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("YouTube", isDirectory: true)

    /// Beolvasás; az olvashatatlan fájlt félreteszi, hogy a következő mentés ne írja felül.
    static func load<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        if let value = try? JSONDecoder().decode(type, from: data) { return value }
        let aside = url.deletingPathExtension().appendingPathExtension("serult.json")
        try? FileManager.default.removeItem(at: aside)
        try? FileManager.default.moveItem(at: url, to: aside)
        return nil
    }

    static func freeSpace(at url: URL) -> Int64? {
        // A legközelebbi létező szülőmappa kötetét nézzük (a célmappa még nem biztos, hogy létezik).
        var u = url
        while !FileManager.default.fileExists(atPath: u.path), u.pathComponents.count > 1 { u.deleteLastPathComponent() }
        guard let v = try? u.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey]) else { return nil }
        if let n = v.volumeAvailableCapacityForImportantUsage, n > 0 { return n }
        return v.volumeAvailableCapacity.map(Int64.init)
    }

    /// Külső meghajtón lévő célmappa esetén: csatlakoztatva van-e a meghajtó.
    static func isVolumeMounted(for url: URL) -> Bool {
        let c = url.standardizedFileURL.pathComponents
        guard c.count > 2, c[1] == "Volumes" else { return true }
        return FileManager.default.fileExists(atPath: "/Volumes/" + c[2])
    }
}
