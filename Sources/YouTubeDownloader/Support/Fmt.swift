import Foundation

/// Méretek, sebességek, idők a felület nyelvének megfelelő alakban.
enum Fmt {
    private static var u: Language.Units { L10n.current.units }

    private static func decimal(_ v: Double, _ digits: Int) -> String {
        String(format: "%.\(digits)f", v).replacingOccurrences(of: ".", with: u.decimal)
    }

    static func bytes(_ n: Int64) -> String {
        let v = Double(max(0, n))
        if v < 1000 { return "\(Int(v)) \(u.bytes)" }
        if v < 999_500 { return "\(Int((v / 1e3).rounded())) k\(u.byte)" }
        if v < 99_950_000 { return decimal(v / 1e6, 1) + " M\(u.byte)" }
        if v < 999_500_000 { return "\(Int((v / 1e6).rounded())) M\(u.byte)" }
        if v < 9_995_000_000 { return decimal(v / 1e9, 2) + " G\(u.byte)" }
        if v < 99_950_000_000 { return decimal(v / 1e9, 1) + " G\(u.byte)" }
        if v < 999_500_000_000 { return "\(Int((v / 1e9).rounded())) G\(u.byte)" }
        return decimal(v / 1e12, 2) + " T\(u.byte)"
    }

    static func speed(_ bytesPerSecond: Double) -> String {
        guard bytesPerSecond > 0 else { return "–" }
        return bytes(Int64(bytesPerSecond)) + "/s"
    }

    static func percent(_ fraction: Double) -> String {
        // Lefelé kerekítünk, hogy a 100 % tényleg a befejezést jelentse.
        "\(Int((min(1, max(0, fraction)) * 100).rounded(.down)))\(u.percent)"
    }

    /// Hátralévő idő szövegesen.
    static func duration(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "–" }
        let s = Int(seconds.rounded(.up))
        if s < 60 { return "\(s) \(u.second)" }
        if s < 3600 { return "\(s / 60) \(u.minute) \(s % 60) \(u.second)" }
        if s < 86400 { return "\(s / 3600) \(u.hour) \(s % 3600 / 60) \(u.minute)" }
        return "\(s / 86400) \(u.day) \(s % 86400 / 3600) \(u.hour)"
    }

    /// Videó hossza óra:perc:másodperc alakban.
    static func clock(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
            : String(format: "%d:%02d", s / 60, s % 60)
    }

    /// Útvonal a saját mappát ~ jellel rövidítve.
    static func path(_ url: URL) -> String {
        (url.path as NSString).abbreviatingWithTildeInPath
    }
}
