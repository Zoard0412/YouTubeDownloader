import Foundation

/// Hálózat nélküli egységtesztek: --selftest
@MainActor
enum SelfTest {
    nonisolated(unsafe) static var failures = 0
    static var count = 0

    static func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
        count += 1
        if got != want { failures += 1; print("✗ \(name)\n    kaptam: \(got)\n    vártam: \(want)") }
    }

    static func run() {
        L10n.current = .hu
        links(); names(); errors(); progress(); formatting(); listing(); versions(); audio(); languages()
        print(failures == 0 ? "✓ mind a(z) \(count) ellenőrzés rendben" : "✗ \(failures) hiba a(z) \(count) ellenőrzésből")
    }

    static func links() {
        func ok(_ s: String, _ l: Link) { check(s, Link.parse(s), .success(l)) }
        func bad(_ s: String, _ e: Link.ParseError) { check(s, Link.parse(s), .failure(e)) }
        let id = "aqz-KE-bpKQ", v = Link.video(id: "aqz-KE-bpKQ")
        ok("https://www.youtube.com/watch?v=\(id)", v)
        ok("  youtube.com/watch?v=\(id)&t=42s \n", v)
        ok("https://m.youtube.com/watch?app=desktop&v=\(id)", v)
        ok("https://music.youtube.com/watch?v=\(id)&si=abc", v)
        ok("https://youtu.be/\(id)?si=xyz", v)
        ok("https://www.youtube.com/shorts/\(id)", v)
        ok("https://www.youtube.com/live/\(id)?feature=share", v)
        ok("https://www.youtube-nocookie.com/embed/\(id)", v)
        ok("https://www.youtube.com/watch?v=\(id)&list=PLabc123", .videoInPlaylist(video: id, list: "PLabc123"))
        ok("https://youtu.be/\(id)?list=PLabc123", .videoInPlaylist(video: id, list: "PLabc123"))
        ok("https://www.youtube.com/watch?v=\(id)&list=RD\(id)&start_radio=1", v)
        ok("https://www.youtube.com/watch?v=\(id)&list=WL&index=3", v)
        ok("https://www.youtube.com/playlist?list=PLabc123", .playlist(id: "PLabc123"))
        ok("https://www.youtube.com/watch?list=PLabc123", .playlist(id: "PLabc123"))
        ok("https://www.youtube.com/@BlenderStudio", .channel(path: "@BlenderStudio", tab: nil))
        ok("@BlenderStudio", .channel(path: "@BlenderStudio", tab: nil))
        ok("https://www.youtube.com/@BlenderStudio/videos", .channel(path: "@BlenderStudio", tab: nil))
        ok("https://www.youtube.com/@BlenderStudio/featured?x=1", .channel(path: "@BlenderStudio", tab: nil))
        ok("https://www.youtube.com/@BlenderStudio/shorts", .channel(path: "@BlenderStudio", tab: .shorts))
        ok("https://www.youtube.com/@BlenderStudio/streams", .channel(path: "@BlenderStudio", tab: .streams))
        ok("https://www.youtube.com/channel/UCz75RVbH8q2jdBJ4SnwuZZQ", .channel(path: "channel/UCz75RVbH8q2jdBJ4SnwuZZQ", tab: nil))
        ok("https://www.youtube.com/c/Blender/videos", .channel(path: "c/Blender", tab: nil))
        ok("https://www.youtube.com/user/BlenderFoundation", .channel(path: "user/BlenderFoundation", tab: nil))
        ok("https://www.youtube.com/BlenderFoundation", .channel(path: "BlenderFoundation", tab: nil))
        ok("https://www.youtube.com/@vil%C3%A1g", .channel(path: "@vil%C3%A1g", tab: nil))
        bad("https://vimeo.com/123", .notYouTube)
        bad("https://notyoutube.com/watch?v=\(id)", .notYouTube)
        bad("szia", .notYouTube)
        bad("https://www.youtube.com/", .unsupported)
        bad("https://www.youtube.com/watch?v=rovid", .unsupported)
        bad("https://www.youtube.com/results?search_query=x", .unsupported)
        bad("https://www.youtube.com/playlist?list=WL", .needsLogin)
        bad("--exec=rm", .notYouTube)
    }

    static func names() {
        check("tiltott jelek", FileNaming.sanitize("A/B: C? \"D\" <E> | F*\\", fallback: "x"), "A⧸B： C？ ＂D＂ ＜E＞ ｜ F＊⧹")
        check("pontok", FileNaming.sanitize("..rejtett. ", fallback: "x"), "rejtett")
        check("üres", FileNaming.sanitize(" / ".replacingOccurrences(of: "/", with: " "), fallback: "id"), "id")
        check("szóközök", FileNaming.sanitize("a\n b\t\tc", fallback: "x"), "a b c")
        let long = FileNaming.sanitize(String(repeating: "őű🎬", count: 100), fallback: "x")
        check("hossz", long.utf8.count <= 190 && long.hasSuffix("…"), true)
        check("sorszám", FileNaming.indexPrefix(7, of: 1200), "0007 - ")
        check("sorszám 2", FileNaming.indexPrefix(7, of: 9), "07 - ")

        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ytd-" + UUID().uuidString)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        func dest() -> String { FileNaming.destination(title: "Vlog", id: "abc", prefix: "", ext: "mkv", in: dir).lastPathComponent }
        for want in ["Vlog.mkv", "Vlog [abc].mkv", "Vlog [abc] 2.mkv"] {
            check("ütközés \(want)", dest(), want)
            FileManager.default.createFile(atPath: dir.appendingPathComponent(want).path, contents: nil)
        }
    }

    static func errors() {
        func kind(_ s: String, _ k: EngineError.Kind) { check(s, EngineError.classify(["ERROR: [youtube] abc: " + s]).kind, k) }
        kind("Sign in to confirm you’re not a bot. Use --cookies-from-browser", .blocked)
        kind("Unable to download API page: HTTP Error 429: Too Many Requests", .blocked)
        kind("Video unavailable. This content isn't available, try again later.", .blocked)
        kind("Sign in to confirm your age. This video may be inappropriate for some users.", .permanent)
        kind("Private video. Sign in if you've been granted access to this video", .permanent)
        kind("Join this channel to get access to members-only content like this video", .permanent)
        kind("Video unavailable", .permanent)
        kind("The uploader has not made this video available in your country", .permanent)
        kind("Premieres in 3 hours", .skipped)
        kind("This live event will begin in 2 days.", .skipped)
        kind("unable to download video data: HTTP Error 403: Forbidden", .transient)
        kind("Unable to download webpage: The read operation timed out", .transient)
        kind("Unable to download webpage: <urlopen error [Errno 8] nodename nor servname provided, or not known>", .offline)
        kind("unable to write data: [Errno 28] No space left on device", .diskFull)
        check("üres hiba", EngineError.classify([]).kind, .transient)
        check("ismeretlen hiba szövege", EngineError.classify(["ERROR: [youtube] abc: Something current"]).message.text, "Nem sikerült: Something current")
    }

    static func progress() {
        var t = ProgressTracker()
        _ = t.consume(#"@@I {"title": "T", "channel": "C", "duration": 100, "width": 3840, "height": 2160, "fps": 59.94, "vcodec": "vp09.00.51.08", "acodec": "opus", "dynamic_range": "HDR10"}"#)
        _ = t.consume(#"@@F [{"format_id": "315", "filesize": 9000, "vcodec": "vp09"}, {"format_id": "251", "filesize": 1000, "vcodec": "none"}]"#)
        check("formátum", t.info?.formatText, "2160p60 HDR · VP9 / Opus")
        check("teljes méret", t.progress.total, 10000)
        _ = t.consume(#"@@P {"status": "downloading", "downloaded_bytes": 4500, "total_bytes": 9000, "speed": 2000, "filename": "/x/a.f315.webm"}"#)
        check("fél kép", t.progress.fraction, 0.45)
        check("fázis", t.progress.phase, .video)
        _ = t.consume(#"@@P {"status": "finished", "downloaded_bytes": 9000, "total_bytes": 9000, "filename": "/x/a.f315.webm"}"#)
        _ = t.consume(#"@@P {"status": "downloading", "downloaded_bytes": 500, "total_bytes": 1000, "speed": 2000, "filename": "/x/a.f251.webm"}"#)
        check("hang fele", t.progress.fraction, 0.95)
        check("hang fázis", t.progress.phase, .audio)
        check("letöltve", t.progress.downloaded, 9500)
        _ = t.consume(#"@@PP {"status": "started", "postprocessor": "Merger"}"#)
        check("összefűzés", t.progress.phase, .finishing)
        check("kész útvonal", t.consume(#"@@D "/x/\u00e1.mkv""#), .done)
        check("útvonal", t.finalPath, "/x/á.mkv")

        // Darabolt adatfolyam: nincs pontos méret, a becslés ugrál – a százalék sosem lép vissza.
        var h = ProgressTracker()
        _ = h.consume(#"@@I {"title": "T", "duration": 36, "vcodec": "vp09", "acodec": "opus"}"#)
        _ = h.consume(#"@@F [{"format_id": "616", "tbr": 2000, "vcodec": "vp09"}, {"format_id": "251", "filesize": 500000, "vcodec": "none"}]"#)
        check("becsült méret", h.progress.total, 9_500_000)
        var last = -1.0, monotone = true
        for (i, est) in [712.0, 9968, 3_739_605, 3_374_973, 4_674_903, 5_712_971, 8_747_274].enumerated() {
            _ = h.consume("@@P {\"status\": \"downloading\", \"downloaded_bytes\": \(i * 1_400_000), \"total_bytes_estimate\": \(est), \"filename\": \"a.f616.mp4\", \"fragment_index\": \(i), \"fragment_count\": 7}")
            if h.progress.fraction < last { monotone = false }
            last = h.progress.fraction
        }
        check("monoton", monotone, true)
        check("becslés jelölve", h.progress.totalIsEstimate, true)
        // Folytatáskor a már kész sáv csak „finished” üzenetet kap, letöltött bájtok nélkül.
        _ = h.consume(#"@@P {"status": "finished", "total_bytes": 10000000, "filename": "a.f616.mp4"}"#)
        check("folytatott sáv", h.progress.downloaded, 10_000_000)

        // Egyetlen fájl (nincs külön hang).
        var s = ProgressTracker()
        _ = s.consume(#"@@I {"title": "T", "filesize": 1000, "vcodec": "avc1", "acodec": "mp4a.40.2", "format_id": "18"}"#)
        check("NA figyelmen kívül", s.consume("@@F NA"), .none)
        _ = s.consume(#"@@P {"status": "downloading", "downloaded_bytes": 250, "total_bytes": 1000, "filename": "a.mp4"}"#)
        check("egy sáv", s.progress.fraction, 0.25)
    }

    static func formatting() {
        check("GB", Fmt.bytes(1_370_000_000), "1,37 GB")
        check("GB nagy", Fmt.bytes(45_120_000_000), "45,1 GB")
        check("MB", Fmt.bytes(12_340_000), "12,3 MB")
        check("MB nagy", Fmt.bytes(421_400_000), "421 MB")
        check("sebesség", Fmt.speed(8_240_000), "8,2 MB/s")
        check("99,9 %", Fmt.percent(0.9999), "99 %")
        check("idő", Fmt.duration(3725), "1 ó 2 p")
        check("perc", Fmt.duration(95), "1 p 35 mp")
        check("óra", Fmt.clock(3725), "1:02:05")
    }

    static func listing() {
        var title: String?
        let a = Lister.parse(#"{"id": "S9K0c4mFcq8", "title": "Cím", "duration": 631, "playlist_channel": "Blender Studio", "playlist_title": "Blender Studio - Videos", "playlist_index": 4}"#,
                             tab: .videos, position: 1, into: &title)
        check("csatornanév", title, "Blender Studio")
        check("sor", a, ListedVideo(id: "S9K0c4mFcq8", title: "Cím", duration: 631, index: 4, tab: .videos, unavailable: nil))
        let p = Lister.parse(#"{"id": "S9K0c4mFcq8", "title": "[Private video]"}"#, tab: nil, position: 2, into: &title)
        check("privát", p?.unavailable, "Privát videó.")
        let m = Lister.parse(#"{"id": "S9K0c4mFcq8", "title": "x", "availability": "subscriber_only"}"#, tab: .videos, position: 2, into: &title)
        check("tagoknak", m?.unavailable != nil, true)
        check("nem videó", Lister.parse(#"{"id": "UCz75RVbH8q2jdBJ4SnwuZZQ"}"#, tab: nil, position: 1, into: &title), nil)
    }

    static func audio() {
        check("minden minőség besorolva", Quality.video.count + Quality.audio.count, Quality.allCases.count)
        check("hangnál nincs kép a kérésben", Quality.audio.allSatisfy { $0.arguments.contains("-x") && !$0.arguments.contains("--merge-output-format") }, true)
        check("képnél nincs hangkivonás", Quality.video.contains { $0.arguments.contains("-x") }, false)
        check("a képek egy változat", Set(Quality.video.map(\.variant)), [""])
        check("a hangok külön változatok", Set(Quality.audio.map(\.variant)).count, 3)

        var t = ProgressTracker()
        _ = t.consume(#"@@I {"title": "T", "duration": 100, "width": null, "height": null, "vcodec": "none", "acodec": "opus", "filesize": 1000, "format_id": "251"}"#)
        check("hangsáv NA", t.consume("@@F NA"), .none)
        _ = t.consume(#"@@P {"status": "downloading", "downloaded_bytes": 400, "total_bytes": 1000, "filename": "/x/a.webm"}"#)
        check("csak hang: százalék", t.progress.fraction, 0.4)
        check("csak hang: fázis", t.progress.phase, .audio)
        let info = t.info!
        check("eredeti hang formátuma", Quality.audioBest.formatText(info), "Opus")
        check("MP3 formátuma", Quality.audioMP3.formatText(info), "MP3")

        let dir = URL(fileURLWithPath: "/nincs/ilyen")
        func work(_ q: Quality) -> String {
            let job = Job(kind: .video, link: .video(id: "aqz-KE-bpKQ"), baseFolder: dir, quality: q, title: "T", state: .ready)
            return job.workFolder(for: VideoItem(videoID: "aqz-KE-bpKQ", title: "T")).path
        }
        check("kép munkamappája", work(.p1080), "/nincs/ilyen/.letoltes/aqz-KE-bpKQ")
        check("hang munkamappája", work(.audioM4A), "/nincs/ilyen/.letoltes/aqz-KE-bpKQ-audioM4A")

        var video = AppModel.Pace(), sound = AppModel.Pace(perSecond: AppModel.Pace.typicalAudio)
        check("nincs hátra semmi", video.estimate, 0)
        video.remaining = 60; sound.remaining = 60
        check("mérés nélkül a kép nem becsülhető", video.estimate, nil)
        check("mérés nélkül a hang becsülhető", sound.estimate, 960_000)
        video.learn(5_000_000, 10); sound.learn(200_000, 10)
        check("mért kép", video.estimate, 30_000_000)
        check("mért hang", sound.estimate, 1_200_000)
    }

    static func languages() {
        check("magyar rendszer", Language.match(["hu-HU"]), .hu)
        check("régió nem számít", Language.match(["pt-BR"]), .pt)
        check("aláhúzásos kód", Language.match(["de_AT"]), .de)
        check("a második nyelv dönt", Language.match(["ja-JP", "fr-FR", "hu-HU"]), .fr)
        check("ismeretlen → angol", Language.match(["ja-JP", "fil-PH"]), .en)
        check("üres → angol", Language.match([]), .en)

        // A kézi nyelvválasztás mentése. Csak a csomag nélküli programból fut, hogy a telepített app beállítását ne érintse.
        if Bundle.main.bundleIdentifier == nil {
            let system = Language.system
            Language.override = .de
            check("kézi nyelv megmarad", Language.override, .de)
            check("a rendszernyelv ettől független", Language.system, system)
            Language.override = nil
            check("visszaállás a rendszerére", Language.override, nil)
        }

        // Minden szöveg megvan minden nyelven, azonos behelyettesítésekkel.
        func holes(_ s: String) -> [String] { s.matches(of: #/\{\d\}/#).map { String($0.output) }.sorted() }
        let others = Language.allCases.filter { $0 != .hu }
        check("van fordítási tábla", L10n.table.count > 150, true)
        for (key, rows) in L10n.table {
            check("fordítások: \(key)", others.filter { (rows[$0] ?? "").isEmpty }.map(\.rawValue), [])
            check("behelyettesítések: \(key)", others.filter { holes(rows[$0] ?? "") != holes(key) }.map(\.rawValue), [])
        }

        let m: Message = "Nincs elég hely: a következő videóhoz kb. \("5 GB") kellene, szabad \("1 GB")."
        check("magyar üzenet", L10n.text(m, in: .hu), "Nincs elég hely: a következő videóhoz kb. 5 GB kellene, szabad 1 GB.")
        check("angol üzenet", L10n.text(m, in: .en), "Not enough space: the next video needs about 5 GB, and 1 GB is free.")
        let odd = "{2} {x} }{", tricky: Message = "Leveszed a listáról: \(odd)?"
        check("kapcsos zárójel a címben", L10n.text(tricky, in: .en), "Remove from the list: {2} {x} }{?")
        check("ismeretlen szöveg marad", L10n.text("Nincs ilyen", in: .en), "Nincs ilyen")

        // Mentés és visszatöltés után is lefordítható a hiba.
        let job = Job(kind: .playlist, link: .playlist(id: "PLx"), baseFolder: URL(fileURLWithPath: "/tmp"), quality: .audioMP3, title: "T", state: .ready)
        job.setItems([VideoItem(videoID: "aqz-KE-bpKQ", title: "V", state: .failed("Nem sikerült: \("x")"))])
        let data = try? JSONEncoder().encode(SavedQueue(jobs: [.init(job)]))
        let back = data.flatMap { try? JSONDecoder().decode(SavedQueue.self, from: $0) }?.jobs.first?.makeJob()
        check("visszatöltött hiba", back?.items.first?.state, .failed(Message(key: "Nem sikerült: {1}", args: ["x"])))
        check("visszatöltött hangminőség", back?.quality, .audioMP3)

        // Az élő adások almappája nyelvváltás után is a meglévő marad.
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("ytd-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let channel = Job(kind: .channel, link: .channel(path: "@x", tab: nil), baseFolder: dir, quality: .best, title: "C", state: .ready)
        let live = VideoItem(videoID: "aqz-KE-bpKQ", title: "V", tab: .streams)
        L10n.current = .en
        check("új almappa az aktuális nyelven", channel.folder(for: live).lastPathComponent, "Live streams")
        try? FileManager.default.createDirectory(at: dir.appendingPathComponent("C/Élő adások"), withIntermediateDirectories: true)
        check("meglévő almappa marad", channel.folder(for: live).lastPathComponent, "Élő adások")
        check("angol szám", Fmt.bytes(1_370_000_000), "1.37 GB")
        check("angol idő", Fmt.duration(3725), "1 h 2 min")
        check("angol százalék", Fmt.percent(0.5), "50%")
        L10n.current = .fr
        check("francia méret", Fmt.bytes(12_340_000), "12,3 Mo")
        L10n.current = .hu
    }

    static func versions() {
        check("újabb", Tools.isNewer("2026.12.01", than: "2026.08.19"), true)
        check("azonos", Tools.isNewer("2026.08.19", than: "2026.8.19"), false)
        check("alverzió", Tools.isNewer("2026.08.19.1", than: "2026.08.19"), true)
        check("régebbi", Tools.isNewer("2025.12.30", than: "2026.01.01"), false)
    }
}
