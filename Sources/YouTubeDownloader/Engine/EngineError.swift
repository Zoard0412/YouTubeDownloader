import Foundation

/// A motor hibaüzeneteinek besorolása: mit mondjunk a felhasználónak, és mit tegyen a sor.
struct EngineError: Error, Equatable {
    enum Kind: String, Codable {
        /// Ennél a videónál végleges, a sor mehet tovább.
        case permanent
        /// Nem hiba, csak nem letölthető (pl. most zajló élő adás).
        case skipped
        /// Átmeneti hiba – újra lehet próbálni.
        case transient
        /// A YouTube korlátoz – az egész sornak várnia kell.
        case blocked
        case offline
        case diskFull
        case folderMissing
    }

    var kind: Kind
    var message: Message
    /// Az eredeti (angol) hibaszöveg a részletekhez.
    var detail: String

    init(_ kind: Kind, _ message: Message, detail: String = "") {
        self.kind = kind; self.message = message; self.detail = detail
    }

    private static let rules: [(Kind, [String], Message)] = [
        (.diskFull, ["no space left on device", "errno 28", "disk quota exceeded"], "Betelt a lemez."),
        (.blocked, ["confirm you're not a bot", "confirm you’re not a bot", "http error 429", "too many requests", "rate-limited", "rate limited",
                    "this content isn't available, try again later"], "A YouTube átmenetileg korlátozza a letöltést."),
        (.permanent, ["confirm your age", "age-restricted", "inappropriate for some users"], "Korhatáros videó, csak bejelentkezve nézhető meg."),
        (.permanent, ["members-only", "join this channel", "members only", "available to this channel's members"], "Csak a csatorna támogató tagjai nézhetik meg."),
        (.permanent, ["requires payment", "purchase", "youtube premium", "music premium", "rent"], "Fizetős tartalom."),
        (.permanent, ["private video", "video is private"], "Privát videó."),
        (.permanent, ["account associated with this video has been terminated", "account has been terminated"], "A videó csatornáját megszüntették."),
        (.permanent, ["copyright"], "Szerzői jogi okból letiltva."),
        (.permanent, ["removed by the uploader", "video has been removed", "deleted video", "no longer available"], "A videót törölték."),
        (.permanent, ["not available in your country", "blocked it in your country", "geo restriction", "geo-restricted", "not made this video available in your country"],
         "Ebben az országban nem elérhető."),
        (.skipped, ["premieres in", "live event will begin", "will begin in", "premiere will begin"], "Még nem kezdődött el (premier vagy élő adás)."),
        (.permanent, ["drm protected", "drm-protected"], "Másolásvédett videó."),
        (.offline, ["failed to resolve", "nodename nor servname", "network is unreachable", "network is down", "no route to host",
                    "name or service not known", "temporary failure in name resolution", "getaddrinfo failed"], "Nincs internetkapcsolat."),
        (.folderMissing, ["permission denied", "read-only file system", "operation not permitted"], "Nem tudok írni a letöltési mappába."),
        (.permanent, ["does not exist", "http error 404"], "Nem létezik ilyen videó, lista vagy csatorna."),
        (.transient, ["http error 403", "http error 5", "timed out", "timeout", "connection reset", "connection aborted", "remote end closed", "incompleteread",
                      "incomplete read", "ssl", "unable to download", "connection refused", "bytes read"], "Megszakadt a kapcsolat a YouTube-bal."),
        (.permanent, ["video unavailable", "video is unavailable", "content isn't available", "is not available", "unavailable"], "A videó nem elérhető."),
        (.permanent, ["requested format is not available", "no video formats found"], "Nem található letölthető formátum. Lehet, hogy a letöltőmotort frissíteni kell."),
        (.permanent, ["ffmpeg", "postprocessing"], "Nem sikerült feldolgozni a letöltött fájlt."),
        (.permanent, ["unable to extract", "signature", "nsig", "please report this issue"], "A YouTube megváltozott – frissíteni kell a letöltőmotort."),
    ]

    static func classify(_ errors: [String]) -> EngineError {
        guard let raw = errors.last(where: { !$0.isEmpty }) else {
            return EngineError(.transient, "A letöltőmotor váratlanul leállt.")
        }
        let detail = errors.joined(separator: "\n")
        let text = detail.lowercased().replacingOccurrences(of: "’", with: "'")
        for (kind, needles, message) in rules where needles.contains(where: { matches(text, $0) }) {
            return EngineError(kind, message, detail: detail)
        }
        return EngineError(.permanent, "Nem sikerült: \(clean(raw))", detail: detail)
    }

    /// Rövid szavaknál szóhatárt is nézünk („rent” ne illeszkedjen a „current” szóra).
    private static func matches(_ text: String, _ needle: String) -> Bool {
        guard needle.count <= 4 else { return text.contains(needle) }
        return text.range(of: "\\b" + NSRegularExpression.escapedPattern(for: needle) + "\\b", options: .regularExpression) != nil
    }

    private static func clean(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "ERROR: ", with: "")
        if let r = t.range(of: #"^\[[^\]]+\] [^:]+: "#, options: .regularExpression) { t.removeSubrange(r) }
        return String(t.prefix(200))
    }
}
