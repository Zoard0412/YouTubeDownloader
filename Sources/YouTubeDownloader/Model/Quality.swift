import Foundation

enum Quality: String, Codable, CaseIterable, Identifiable {
    case best, p2160, p1440, p1080, p720, compatible
    /// Csak hang.
    case audioBest, audioM4A, audioMP3

    static let video: [Quality] = [.best, .p2160, .p1440, .p1080, .p720, .compatible]
    static let audio: [Quality] = [.audioBest, .audioM4A, .audioMP3]

    var isAudio: Bool { Self.audio.contains(self) }

    /// Ugyanannak a videónak a külön letölthető változatai: a kép (bármilyen felbontásban) és a hangformátumok.
    /// A képé üres, így a korábbi nyilvántartás érvényes marad.
    var variant: String { isAudio ? rawValue : "" }

    var id: String { rawValue }

    var title: Message {
        switch self {
        case .best: return "Legjobb elérhető"
        case .p2160: return "Legfeljebb 4K (2160p)"
        case .p1440: return "Legfeljebb 1440p"
        case .p1080: return "Legfeljebb 1080p"
        case .p720: return "Legfeljebb 720p"
        case .compatible: return "QuickTime-barát (H.264, max. 1080p)"
        case .audioBest: return "Legjobb elérhető (eredeti hang)"
        case .audioM4A: return "M4A (iPhone, Zene app)"
        case .audioMP3: return "MP3 (bármilyen lejátszó)"
        }
    }

    var shortTitle: Message {
        switch self {
        case .best: return "legjobb minőség"
        case .p2160: return "max. \("4K")"
        case .p1440: return "max. \("1440p")"
        case .p1080: return "max. \("1080p")"
        case .p720: return "max. \("720p")"
        case .compatible: return "QuickTime-barát"
        case .audioBest: return "csak hang"
        case .audioM4A: return "csak hang (\("M4A"))"
        case .audioMP3: return "csak hang (\("MP3"))"
        }
    }

    /// Felbontás > képkockaszám > HDR a sorrend. Azonos felbontásnál a VP9 nyer: a YouTube ezt adja a legnagyobb
    /// bitrátával, és minden Apple Silicon gép hardveresen játssza le (az AV1-et csak az M3-tól). A 8K csak AV1-ben létezik,
    /// azt így is megkapjuk, mert a felbontás előbbre való.
    var arguments: [String] {
        func sorted(_ res: String) -> [String] {
            ["-f", "bv*+ba/b", "-S", "\(res),fps,hdr:12,vcodec:vp9.2", "--merge-output-format", "mkv"]
        }
        switch self {
        case .best: return sorted("res")
        case .p2160: return sorted("res:2160")
        case .p1440: return sorted("res:1440")
        case .p1080: return sorted("res:1080")
        case .p720: return sorted("res:720")
        case .compatible:
            return ["-f", "bv*[vcodec^=avc1]+ba[acodec^=mp4a]/b[vcodec^=avc1]/bv*+ba/b", "-S", "res,fps", "--merge-output-format", "mp4"]
        // Az első kettő átkódolás nélkül menti a YouTube hangsávját; átalakítás csak akkor van, ha nincs AAC-sáv.
        case .audioBest: return ["-f", "ba/b", "-x"]
        case .audioM4A: return ["-f", "ba[ext=m4a]/ba[acodec^=mp4a]/ba/b", "-x", "--audio-format", "m4a", "--audio-quality", "0"]
        case .audioMP3: return ["-f", "ba/b", "-x", "--audio-format", "mp3", "--audio-quality", "0"]
        }
    }

    /// A kész fájl formátuma a listában; hangnál a kép adatai nem érdekesek.
    func formatText(_ info: VideoInfo) -> String {
        switch self {
        case .audioBest: return info.audioCodec.flatMap(VideoInfo.codecName) ?? ""
        case .audioM4A: return "AAC"
        case .audioMP3: return "MP3"
        default: return info.formatText
        }
    }
}
