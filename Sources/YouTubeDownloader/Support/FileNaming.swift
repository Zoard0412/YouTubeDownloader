import Foundation

/// Biztonságos, minden fájlrendszeren (külső exFAT meghajtón is) érvényes nevek.
enum FileNaming {
    private static let replacements: [Character: Character] = [
        "/": "⧸", "\\": "⧹", ":": "：", "*": "＊", "?": "？", "\"": "＂", "<": "＜", ">": "＞", "|": "｜",
    ]

    /// `maxBytes`: a fájlrendszer 255 bájtos korlátjából hely marad a sorszámnak, azonosítónak és kiterjesztésnek.
    static func sanitize(_ raw: String, fallback: String, maxBytes: Int = 190) -> String {
        var out = ""
        for ch in raw.precomposedStringWithCanonicalMapping {
            if let r = replacements[ch] {
                out.append(r)
            } else if ch.isNewline || ch == "\t" {
                out.append(" ")
            } else if ch.unicodeScalars.allSatisfy({ $0.properties.generalCategory == .control }) {
                continue
            } else {
                out.append(ch)
            }
        }
        out = out.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
        while out.hasPrefix(".") { out.removeFirst() }
        out = out.trimmingCharacters(in: .whitespaces)
        if out.utf8.count > maxBytes {
            while out.utf8.count > maxBytes - 3 { out.removeLast() }
            out = out.trimmingCharacters(in: .whitespaces) + "…"
        }
        while out.hasSuffix(".") || out.hasSuffix(" ") { out.removeLast() }
        return out.isEmpty ? fallback : out
    }

    /// Végleges fájlnév; ha már foglalt (azonos című másik videó), a videó azonosítója kerül mögé. Soha nem ír felül.
    static func destination(title: String, id: String, prefix: String, ext: String, in folder: URL) -> URL {
        let base = prefix + sanitize(title, fallback: id)
        let fm = FileManager.default
        var url = folder.appendingPathComponent("\(base).\(ext)")
        if !fm.fileExists(atPath: url.path) { return url }
        url = folder.appendingPathComponent("\(base) [\(id)].\(ext)")
        var n = 2
        while fm.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent("\(base) [\(id)] \(n).\(ext)")
            n += 1
        }
        return url
    }

    /// Lejátszási lista sorszáma: „007 - ”.
    static func indexPrefix(_ index: Int, of count: Int) -> String {
        let width = max(2, String(count).count)
        return String(format: "%0\(width)d - ", index)
    }
}
