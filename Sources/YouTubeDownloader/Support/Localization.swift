import Foundation

/// A felület nyelvei. A forráskódban a magyar szöveg áll, a többi a `Translations.swift`-ben van.
enum Language: String, CaseIterable, Identifiable {
    // Az első helyen a magyar áll: a csatornák almappáinál ez a sorrend dönt (lásd `ChannelTab.folderNames`).
    case hu, en, de, es, fr, it, pl, pt

    var id: String { rawValue }

    /// A nyelv neve a saját nyelvén.
    var name: String {
        switch self {
        case .hu: return "Magyar"
        case .en: return "English"
        case .de: return "Deutsch"
        case .es: return "Español"
        case .fr: return "Français"
        case .it: return "Italiano"
        case .pl: return "Polski"
        case .pt: return "Português"
        }
    }

    struct Units {
        var decimal = ",", byte = "B", bytes = "bytes", day = "d", hour = "h", minute = "min", second = "s", percent = " %"
    }

    var units: Units {
        switch self {
        case .hu: return Units(bytes: "bájt", day: "nap", hour: "ó", minute: "p", second: "mp")
        case .en: return Units(decimal: ".", percent: "%")
        case .de: return Units(bytes: "Byte", day: "T")
        case .es: return Units()
        case .fr: return Units(byte: "o", bytes: "octets", day: "j")
        case .it: return Units(bytes: "byte", day: "g", percent: "%")
        case .pl: return Units(bytes: "B", percent: "%")
        case .pt: return Units(percent: "%")
        }
    }

    /// Az első támogatott nyelv a rendszer sorrendjében; ha egyik sem az, angol.
    static func match(_ preferred: [String]) -> Language {
        for code in preferred {
            if let l = Language(rawValue: String(code.lowercased().prefix { $0 != "-" && $0 != "_" })) { return l }
        }
        return .en
    }

    /// A Mac nyelve, az appnak külön beállított nyelvtől függetlenül.
    static var system: Language {
        let global = CFPreferencesCopyValue("AppleLanguages" as CFString, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return match(global as? [String] ?? Locale.preferredLanguages)
    }

    /// Az appnak külön beállított nyelv; `nil`, ha a rendszerét követi. Ugyanaz az adat, amit a macOS
    /// Rendszerbeállítások › Nyelv és régió › Alkalmazások listája is ír, így a kettő mindig egyezik.
    static var override: Language? {
        get {
            let own = CFPreferencesCopyValue("AppleLanguages" as CFString, kCFPreferencesCurrentApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
            return (own as? [String]).map(match)
        }
        set {
            if let newValue {
                UserDefaults.standard.set([newValue.rawValue], forKey: "AppleLanguages")
            } else {
                UserDefaults.standard.removeObject(forKey: "AppleLanguages")
            }
        }
    }
}

/// Fordítható szöveg: a magyar eredeti és a behelyettesített értékek. Így a már eltárolt üzenetek
/// (pl. egy videó hibája) is a mindenkori nyelven jelennek meg.
struct Message: Equatable, ExpressibleByStringInterpolation, CustomStringConvertible, CustomDebugStringConvertible {
    /// `{1}`, `{2}`… jelöli az értékek helyét.
    var key: String
    var args: [String]

    init(key: String, args: [String] = []) { self.key = key; self.args = args }
    init(stringLiteral value: String) { self.init(key: value) }
    init(stringInterpolation i: StringInterpolation) { self.init(key: i.key, args: i.args) }

    struct StringInterpolation: StringInterpolationProtocol {
        var key = "", args: [String] = []
        init(literalCapacity: Int, interpolationCount: Int) {}
        mutating func appendLiteral(_ s: String) { key += s }
        mutating func appendInterpolation<T>(_ value: T) {
            args.append("\(value)")
            key += "{\(args.count)}"
        }
    }

    var text: String { L10n.text(self, in: L10n.current) }
    var description: String { text }
    var debugDescription: String { "»\(text)«" }
}

func tr(_ message: Message) -> String { message.text }

enum L10n {
    nonisolated(unsafe) static var current: Language = Language.override ?? .system

    /// Magyar eredeti → nyelv → fordítás.
    static let table: [String: [Language: String]] = {
        var t: [String: [Language: String]] = [:]
        var key = ""
        for line in Translations.text.split(separator: "\n") {
            if line.hasPrefix("= ") {
                key = String(line.dropFirst(2))
                t[key] = [:]
            } else if let l = Language(rawValue: String(line.prefix(2))) {
                t[key]?[l] = String(line.dropFirst(3))
            }
        }
        return t
    }()

    static func text(_ m: Message, in language: Language) -> String {
        let pattern = language == .hu ? m.key : table[m.key]?[language] ?? m.key
        guard !m.args.isEmpty else { return pattern }
        // Egy menetben cserélünk, hogy a behelyettesített szövegben (pl. videócímben) lévő „{1}” érintetlen maradjon.
        var out = "", rest = Substring(pattern)
        while let open = rest.firstIndex(of: "{") {
            out += rest[..<open]
            rest = rest[open...]
            guard let close = rest.firstIndex(of: "}"), let n = Int(rest[rest.index(after: open)..<close]), m.args.indices.contains(n - 1) else {
                out.append("{")
                rest = rest.dropFirst()
                continue
            }
            out += m.args[n - 1]
            rest = rest[rest.index(after: close)...]
        }
        return out + rest
    }
}
