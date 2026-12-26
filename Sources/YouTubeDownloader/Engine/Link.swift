import Foundation

/// A beírt link értelmezése.
enum Link: Equatable {
    case video(id: String)
    case playlist(id: String)
    /// Egy lejátszási listából megnyitott videó – a felhasználó dönt, melyiket kéri.
    case videoInPlaylist(video: String, list: String)
    /// `path`: pl. „@nev” vagy „channel/UC…”; `tab`: csak akkor van, ha kifejezetten egy fület kértek.
    case channel(path: String, tab: ChannelTab?)

    enum ParseError: Error, Equatable {
        case notYouTube
        case unsupported
        case needsLogin

        var message: Message {
            switch self {
            case .notYouTube: return "Ez nem YouTube-link. Videó, lejátszási lista vagy csatorna címét illeszd be."
            case .unsupported: return "Ebből a YouTube-linkből nem derül ki, melyik videót, listát vagy csatornát töltsem le."
            case .needsLogin: return "Ez a személyes listád (Megnézendő vagy Kedvelt videók), ami csak bejelentkezve érhető el, ezért nem tölthető le."
            }
        }
    }

    static func parse(_ input: String) -> Result<Link, ParseError> {
        var text = input.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "<>\"'")))
        if text.hasPrefix("@"), !text.contains("/"), text.count > 1 { text = "https://www.youtube.com/" + text }
        if !text.contains("://") { text = "https://" + text }
        guard let comps = URLComponents(string: text), let host = comps.host?.lowercased(),
              ["http", "https"].contains(comps.scheme?.lowercased() ?? "") else { return .failure(.notYouTube) }

        let parts = comps.percentEncodedPath.split(separator: "/").map(String.init)
        let query = Dictionary((comps.queryItems ?? []).map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { a, _ in a })
        let list = query["list"].flatMap { isListID($0) ? $0 : nil }

        if host == "youtu.be" || host == "www.youtu.be" {
            guard let id = parts.first, isVideoID(id) else { return .failure(.unsupported) }
            return combine(video: id, list: list)
        }
        let youtube = ["youtube.com", "youtube-nocookie.com"].contains { host == $0 || host.hasSuffix("." + $0) }
        guard youtube else { return .failure(.notYouTube) }

        guard let first = parts.first else { return .failure(.unsupported) }
        switch first.lowercased() {
        case "watch":
            if let id = query["v"], isVideoID(id) { return combine(video: id, list: list) }
            return list.map(playlist) ?? .failure(.unsupported)
        case "shorts", "live", "embed", "v", "e":
            if parts.count > 1, isVideoID(parts[1]) { return combine(video: parts[1], list: list) }
            return list.map(playlist) ?? .failure(.unsupported)
        case "playlist":
            return list.map(playlist) ?? .failure(.unsupported)
        case "channel", "c", "user":
            guard parts.count > 1 else { return .failure(.unsupported) }
            return .success(.channel(path: first.lowercased() + "/" + parts[1], tab: tab(parts, at: 2)))
        case let s where s.hasPrefix("@") || s.hasPrefix("%40"):
            guard s.count > 1 else { return .failure(.unsupported) }
            let handle = first.hasPrefix("@") ? first : "@" + first.dropFirst(3)
            return .success(.channel(path: handle, tab: tab(parts, at: 1)))
        case "feed", "results", "hashtag", "gaming", "premium", "account", "post", "clip", "t", "about", "redirect", "signin":
            return .failure(.unsupported)
        default:
            // Régi, egyedi csatornacím: youtube.com/Nev
            guard parts.count == 1 || tab(parts, at: 1) != nil || parts.count == 2 && isChannelPage(parts[1]) else { return .failure(.unsupported) }
            return .success(.channel(path: first, tab: tab(parts, at: 1)))
        }
    }

    private static func combine(video: String, list: String?) -> Result<Link, ParseError> {
        guard let list else { return .success(.video(id: video)) }
        // A „Mix” (RD…) végtelen, személyre szabott ajánló, nem valódi lista; a személyes listákhoz bejelentkezés kellene.
        if list.hasPrefix("RD") && !list.hasPrefix("RDCLAK") || personal.contains(list) { return .success(.video(id: video)) }
        return .success(.videoInPlaylist(video: video, list: list))
    }

    private static func playlist(_ id: String) -> Result<Link, ParseError> {
        personal.contains(id) ? .failure(.needsLogin) : .success(.playlist(id: id))
    }

    private static let personal: Set<String> = ["WL", "LL", "LM", "HL"]

    /// Az alapértelmezett és a „Videók” fül is a teljes csatornát jelenti; csak a Shorts és az Élő fül szűkít.
    private static func tab(_ parts: [String], at i: Int) -> ChannelTab? {
        guard parts.count > i else { return nil }
        switch parts[i].lowercased() {
        case "shorts": return .shorts
        case "streams", "live": return .streams
        default: return nil
        }
    }

    private static func isChannelPage(_ s: String) -> Bool {
        ["videos", "featured", "playlists", "community", "posts", "about", "podcasts", "releases", "courses", "store", "search"].contains(s.lowercased())
    }

    static func isVideoID(_ s: String) -> Bool {
        s.utf8.count == 11 && s.allSatisfy(isIDCharacter)
    }

    private static func isListID(_ s: String) -> Bool {
        s.count >= 2 && s.allSatisfy(isIDCharacter)
    }

    private static func isIDCharacter(_ c: Character) -> Bool {
        c.isASCII && (c.isLetter || c.isNumber || c == "-" || c == "_")
    }
}

/// A csatorna fülei, amelyeken videók vannak.
enum ChannelTab: String, Codable, CaseIterable {
    case videos, shorts, streams

    var title: Message {
        switch self {
        case .videos: return "Videók"
        case .shorts: return "Shorts"
        case .streams: return "Élő adások"
        }
    }

    /// A csatorna mappáján belüli almappa neve minden nyelven; a sima videókhoz nincs almappa.
    var folderNames: [String]? { self == .videos ? nil : Language.allCases.map { L10n.text(title, in: $0) } }
}
