import Foundation

struct VideoInfo: Equatable {
    var title: String
    var channel: String?
    var duration: Double?
    var width: Int?
    var height: Int?
    var fps: Double?
    var videoCodec: String?
    var audioCodec: String?
    var hdr: Bool

    /// Pl. „2160p60 HDR · VP9 / Opus”
    var formatText: String {
        var parts: [String] = []
        if let w = width, let h = height, min(w, h) > 0 {
            var s = "\(min(w, h))p"
            if let fps, fps > 31 { s += "\(Int(fps.rounded()))" }
            if hdr { s += " HDR" }
            parts.append(s)
        }
        let codecs = [videoCodec, audioCodec].compactMap { $0.flatMap(Self.codecName) }
        if !codecs.isEmpty { parts.append(codecs.joined(separator: " / ")) }
        return parts.joined(separator: " · ")
    }

    static func codecName(_ c: String) -> String? {
        let c = c.lowercased()
        if c == "none" || c.isEmpty { return nil }
        for (p, name) in [("av01", "AV1"), ("vp09", "VP9"), ("vp9", "VP9"), ("vp8", "VP8"), ("avc", "H.264"), ("hev", "H.265"), ("hvc", "H.265"),
                          ("opus", "Opus"), ("mp4a", "AAC"), ("vorbis", "Vorbis"), ("ec-3", "E-AC-3"), ("ac-3", "AC-3")] where c.hasPrefix(p) {
            return name
        }
        return c
    }
}

struct Progress: Equatable {
    enum Phase: Equatable { case video, audio, finishing }
    var phase: Phase = .video
    var fraction: Double = 0
    var downloaded: Int64 = 0
    var total: Int64 = 0
    /// A teljes méret becslés (a darabolt adatfolyamoknál a YouTube nem közli előre a pontosat).
    var totalIsEstimate = false
    /// bájt/mp
    var speed: Double = 0
    var eta: Double?
}

/// A motor soraiból egyetlen, folyamatosan növekvő állapotot állít elő a külön letöltött kép- és hangsávból.
struct ProgressTracker {
    struct Part {
        var formatID: String
        var isVideo: Bool
        /// Előre ismert vagy becsült méret.
        var planned: Int64
        var exact: Bool
        var downloaded: Int64 = 0
        var fraction: Double = 0
        var done = false
    }

    private(set) var info: VideoInfo?
    private(set) var parts: [Part] = []
    private(set) var progress = Progress()
    private(set) var finalPath: String?
    private var lastSpeedAt = Date.distantPast
    private var approxSize: Int64 = 0

    static let arguments: [String] = [
        "--newline", "--progress", "--no-quiet", "--no-simulate", "--progress-delta", "0.25",
        "--progress-template", "download:@@P %(progress.{status,downloaded_bytes,total_bytes,total_bytes_estimate,speed,filename,fragment_index,fragment_count})j",
        "--progress-template", "postprocess:@@PP %(progress.{status,postprocessor})j",
        "--print", "before_dl:@@I %(.{title,channel,uploader,duration,width,height,fps,vcodec,acodec,dynamic_range,filesize,filesize_approx,tbr,format_id})j",
        "--print", "before_dl:@@F %(requested_formats.:.{format_id,filesize,filesize_approx,tbr,vcodec})j",
        "--print", "after_move:@@D %(filepath)j",
    ]

    enum Change { case none, info, progress, done }

    /// `now` a tesztek kedvéért adható meg.
    mutating func consume(_ line: String, now: Date = Date()) -> Change {
        guard line.hasPrefix("@@"), let space = line.firstIndex(of: " ") else { return .none }
        let tag = line[..<space]
        let json = try? JSONSerialization.jsonObject(with: Data(line[line.index(after: space)...].utf8), options: .fragmentsAllowed)
        switch tag {
        case "@@I":
            guard let o = json as? [String: Any] else { return .none }
            let duration = Self.number(o["duration"])
            info = VideoInfo(title: o["title"] as? String ?? "", channel: (o["channel"] ?? o["uploader"]) as? String, duration: duration,
                             width: Self.number(o["width"]).map { Int($0) }, height: Self.number(o["height"]).map { Int($0) }, fps: Self.number(o["fps"]),
                             videoCodec: o["vcodec"] as? String, audioCodec: o["acodec"] as? String,
                             hdr: (o["dynamic_range"] as? String).map { $0 != "SDR" } ?? false)
            parts = [Self.part(o, duration: duration)]
            recompute()
            return .info
        case "@@F":
            guard let list = json as? [[String: Any]], !list.isEmpty else { return .none }
            parts = list.map { Self.part($0, duration: info?.duration) }
            recompute()
            return .info
        case "@@P":
            guard let o = json as? [String: Any] else { return .none }
            update(o, now: now)
            return .progress
        case "@@PP":
            guard let o = json as? [String: Any], o["status"] as? String == "started" else { return .none }
            for i in parts.indices { parts[i].done = true; parts[i].fraction = 1 }
            progress.phase = .finishing
            progress.speed = 0
            recompute()
            return .progress
        case "@@D":
            finalPath = json as? String
            return .done
        default:
            return .none
        }
    }

    private static func number(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue }

    private static func part(_ o: [String: Any], duration: Double?) -> Part {
        let exact = number(o["filesize"])
        // Bitrátából (kbit/s) is becsülhető a méret.
        let estimate = number(o["filesize_approx"]) ?? number(o["tbr"]).flatMap { t in duration.map { t * 125 * $0 } }
        return Part(formatID: o["format_id"] as? String ?? "", isVideo: (o["vcodec"] as? String ?? "none") != "none",
                    planned: Int64(exact ?? estimate ?? 0), exact: exact != nil)
    }

    private mutating func update(_ o: [String: Any], now: Date) {
        if parts.isEmpty { parts = [Part(formatID: "", isVideo: true, planned: 0, exact: false)] }
        let file = o["filename"] as? String ?? ""
        let i = parts.firstIndex { !$0.formatID.isEmpty && file.contains(".f\($0.formatID).") } ?? parts.firstIndex { !$0.done } ?? parts.count - 1
        let total = Self.number(o["total_bytes"]), estimate = Self.number(o["total_bytes_estimate"])
        let downloaded = Self.number(o["downloaded_bytes"])

        if o["status"] as? String == "finished" {
            let size = Int64(total ?? downloaded ?? Double(parts[i].planned))
            parts[i].downloaded = size
            parts[i].planned = size
            parts[i].exact = true
            parts[i].done = true
            parts[i].fraction = 1
        } else {
            parts[i].downloaded = max(parts[i].downloaded, Int64(downloaded ?? 0))
            if let total {
                parts[i].planned = Int64(total)
                parts[i].exact = true
                parts[i].fraction = max(parts[i].fraction, min(1, Double(parts[i].downloaded) / max(1, total)))
            } else if let index = Self.number(o["fragment_index"]), let count = Self.number(o["fragment_count"]), count > 0 {
                // Az első néhány darab után már jobb a futás közbeni becslés, mint a névleges bitrátából számolt.
                if let estimate, index >= max(3, count * 0.05) || parts[i].planned == 0 { parts[i].planned = Int64(estimate) }
                parts[i].planned = max(parts[i].planned, parts[i].downloaded)
                parts[i].exact = false
                parts[i].fraction = max(parts[i].fraction, min(1, index / count))
            } else if let estimate, estimate > 0 {
                parts[i].planned = max(Int64(estimate), parts[i].downloaded)
                parts[i].exact = false
                parts[i].fraction = max(parts[i].fraction, min(1, Double(parts[i].downloaded) / estimate))
            }
        }
        progress.phase = parts[i].isVideo ? .video : .audio
        if let s = Self.number(o["speed"]), s > 0 {
            // Simítás, hogy a kijelzett sebesség ne ugráljon.
            progress.speed = progress.speed > 0 ? progress.speed * 0.7 + s * 0.3 : s
            lastSpeedAt = now
        } else if now.timeIntervalSince(lastSpeedAt) > 3 {
            progress.speed = 0
        }
        recompute()
    }

    private mutating func recompute() {
        let known = parts.allSatisfy { $0.planned > 0 }
        progress.downloaded = parts.reduce(0) { $0 + $1.downloaded }
        progress.total = known ? parts.reduce(0) { $0 + max($1.planned, $1.downloaded) } : 0
        progress.totalIsEstimate = !parts.allSatisfy(\.exact)
        let f: Double
        if known {
            let sum = parts.reduce(0.0) { $0 + Double($1.planned) }
            f = parts.reduce(0.0) { $0 + $1.fraction * Double($1.planned) } / max(1, sum)
        } else {
            f = parts.isEmpty ? 0 : parts.reduce(0.0) { $0 + $1.fraction } / Double(parts.count)
        }
        // A becslés pontosodása miatt sem lépünk vissza.
        progress.fraction = max(progress.fraction, min(1, f))
        // Az első pillanatok sebességéből még nem becslünk időt.
        progress.eta = progress.speed > 1000 && progress.total > 0 && (progress.downloaded > 1_000_000 || progress.fraction > 0.1)
            ? Double(max(0, progress.total - progress.downloaded)) / progress.speed : nil
    }
}
