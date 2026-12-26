import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var dropping = false

    var body: some View {
        VStack(spacing: 0) {
            LinkBar()
            Divider()
            if model.jobs.isEmpty {
                VStack(spacing: 12) {
                    Banners()
                    EmptyState().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(16)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        Banners()
                        if !model.active.isEmpty {
                            // Külön tároló és azonosító: ugyanaz a videó lent, a listában is szerepel, és a közös
                            // lusta listában az azonos azonosítók összekevernék a kártyát a sorral.
                            VStack(alignment: .leading, spacing: 8) {
                                Text(tr("Most töltődik")).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                                ForEach(model.active, id: \.activeID) { ActiveCard(item: $0) }
                            }
                            .id("most-toltodik")
                        }
                        HStack {
                            Text(tr("Letöltési lista")).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                            Spacer()
                            if model.flags.canClear {
                                Button(tr("Kész elemek törlése a listáról")) { model.clearFinished() }.buttonStyle(.link)
                                    .help(tr("A letöltött fájlok megmaradnak"))
                            }
                        }
                        .padding(.top, model.active.isEmpty ? 0 : 8)
                        ForEach(model.jobs) { JobSection(job: $0) }
                    }
                    .padding(16)
                }
                Divider()
                StatusBar(live: model.live)
            }
        }
        .frame(minWidth: 820, minHeight: 540)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay {
            if dropping {
                RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.accent, style: StrokeStyle(lineWidth: 3, dash: [10, 6])).padding(6)
            }
        }
        .onDrop(of: [.url, .plainText], isTargeted: $dropping, perform: drop)
        .tint(Theme.accent)
        .confirmationDialog(tr("Mit töltsek le?"), isPresented: Binding(get: { model.choice != nil }, set: { if !$0 { model.choice = nil } }),
                            presenting: model.choice) { c in
            Button(tr("Csak ezt a videót")) { model.add(.video(id: c.video)) }
            Button(tr("A teljes lejátszási listát")) { model.add(.playlist(id: c.list)) }
            Button(tr("Mégse"), role: .cancel) {}
        } message: { _ in
            Text(tr("A link egy lejátszási lista egyik videójára mutat."))
        }
    }

    private func drop(_ providers: [NSItemProvider]) -> Bool {
        guard let p = providers.first(where: { $0.canLoadObject(ofClass: URL.self) || $0.canLoadObject(ofClass: String.self) }) else { return false }
        if p.canLoadObject(ofClass: URL.self) {
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                if let url { Task { @MainActor in model.submit(text: url.absoluteString) } }
            }
        } else {
            _ = p.loadObject(ofClass: String.self) { text, _ in
                if let text { Task { @MainActor in model.submit(text: text) } }
            }
        }
        return true
    }
}

struct LinkBar: View {
    @EnvironmentObject private var model: AppModel
    @FocusState private var focused: Bool
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "link").foregroundStyle(.secondary)
                    TextField(tr("Videó, lejátszási lista vagy csatorna linkje"), text: $model.linkText)
                        .textFieldStyle(.plain).font(.title3)
                        .focused($focused)
                        .onSubmit { model.submit() }
                        .onChange(of: model.linkText) { if !model.linkText.isEmpty { model.linkError = nil } }
                    if !model.linkText.isEmpty {
                        IconButton("xmark.circle.fill", tr("Törlés")) { model.linkText = ""; model.linkError = nil }.foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal, 12).frame(height: 40)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(focused ? Theme.accent.opacity(0.7) : Theme.line, lineWidth: focused ? 2 : 1))

                Button { model.submit() } label: {
                    Label(tr("Letöltés"), systemImage: "arrow.down.to.line").font(.title3.weight(.semibold)).padding(.horizontal, 8).frame(height: 28)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .disabled(model.linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if let error = model.linkError {
                Label(error.text, systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
            }
            HStack(spacing: 8) {
                Image(systemName: "folder.fill").foregroundStyle(Theme.accent)
                Text(Fmt.path(model.folder)).lineLimit(1).truncationMode(.middle).help(model.folder.path)
                Button(tr("Módosítás…")) { model.chooseFolder() }
                Button(tr("Megnyitás")) { model.openFolder() }
                Spacer(minLength: 16)
                if model.audioOnly {
                    Picker(tr("Formátum:"), selection: $model.audioQuality) {
                        ForEach(Quality.audio) { Text($0.title.text).tag($0) }
                    }
                    .fixedSize()
                } else {
                    Picker(tr("Minőség:"), selection: $model.quality) {
                        ForEach(Quality.video) { Text($0.title.text).tag($0) }
                    }
                    .fixedSize()
                }
                // A választótól jobbra áll, hogy átkapcsoláskor ne mozduljon el az egér alól.
                Toggle(tr("Csak hang"), isOn: $model.audioOnly)
                    .toggleStyle(.switch).controlSize(.small).fixedSize()
                    .help(tr("Csak a videók hangját tölti le. A most hozzáadott linkekre érvényes, a már listában lévőkre nem."))
                IconButton("gearshape", tr("Beállítások")) { showSettings = true }
                    .popover(isPresented: $showSettings, arrowEdge: .bottom) { SettingsPopover() }
            }
        }
        .padding(16)
        .onAppear { focused = true }
    }
}

struct SettingsPopover: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            Section {
                Picker(selection: $model.language) {
                    Text(tr("A rendszer nyelve (\(Language.system.name))")).tag(Language?.none)
                    Divider()
                    ForEach(Language.allCases) { Text($0.name).tag(Optional($0)) }
                } label: {
                    // Az ikon segít visszatalálni, ha valaki ismeretlen nyelvre váltott.
                    Label(tr("Nyelv"), systemImage: "globe")
                }
                if model.languageNeedsRestart {
                    Text(tr("A felső menüsor többi része az app következő indításakor vált nyelvet.")).font(.caption).foregroundStyle(.secondary)
                }
            }
            Section(tr("Letöltés")) {
                Picker(tr("Egyszerre letöltött videók"), selection: $model.parallel) {
                    ForEach(1...4, id: \.self) { Text("\($0)").tag($0) }
                }
                Text(tr("Az 1 a legbiztosabb: több párhuzamos letöltésnél a YouTube hamarabb korlátoz.")).font(.caption).foregroundStyle(.secondary)
            }
            Section(tr("Csatorna letöltésekor")) {
                Toggle(tr("Shorts videók is"), isOn: $model.includeShorts)
                Toggle(tr("Élő adások felvételei is"), isOn: $model.includeStreams)
            }
            Section(tr("Letöltőmotor (yt-dlp)")) {
                LabeledContent(tr("Verzió"), value: model.tools?.version ?? tr("nincs telepítve"))
                switch model.update {
                case .installing:
                    HStack { ProgressView().controlSize(.small); Text(tr("Frissítés letöltése…")) }
                case .installed(let v):
                    Label(tr("A legfrissebb verzió van telepítve (\(v))."), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                default:
                    if case .failed(let m) = model.update { Text(m.text).font(.caption).foregroundStyle(.orange) }
                    Button(tr("Frissítés keresése és telepítése")) { model.installEngine() }
                }
                Text(tr("Ha a letöltések hirtelen nem működnek, először ezt frissítsd: a YouTube gyakran változik.")).font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct Banners: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        switch model.engine {
        case .missing:
            Banner(symbol: "exclamationmark.triangle.fill", color: .orange, text: tr("Hiányzik a letöltőmotor (yt-dlp).")) {
                if model.update == .installing { ProgressView().controlSize(.small) } else { Button(tr("Telepítés")) { model.installEngine() } }
            }
        case .ready(let t) where t.ffmpegFolder == nil:
            Banner(symbol: "exclamationmark.triangle.fill", color: .orange,
                   text: tr("Hiányzik az FFmpeg, ami a letöltött képet és hangot feldolgozza. Telepítés a Terminálban: brew install ffmpeg")) {
                Button(tr("Ellenőrzés újra")) { Task { await model.locateEngine() } }
            }
        default: EmptyView()
        }

        switch model.update {
        case .available(let v):
            Banner(symbol: "arrow.down.circle.fill", color: .blue, text: tr("Frissebb letöltőmotor érhető el (\(v)). A YouTube változásai miatt érdemes frissíteni.")) {
                Button(tr("Frissítés")) { model.installEngine() }
                IconButton("xmark", tr("Elrejtés")) { model.dismissUpdate() }
            }
        case .installing where model.engine != .missing:
            Banner(symbol: "arrow.down.circle.fill", color: .blue, text: tr("Letöltőmotor frissítése…")) { ProgressView().controlSize(.small) }
        case .failed(let m):
            Banner(symbol: "exclamationmark.triangle.fill", color: .orange, text: tr("Nem sikerült a motor frissítése. \(m)")) {
                Button(tr("Újra")) { model.installEngine() }
                IconButton("xmark", tr("Elrejtés")) { model.dismissUpdate() }
            }
        default: EmptyView()
        }

        switch model.pause {
        case .restored:
            Banner(symbol: "clock.arrow.circlepath", color: .blue, text: tr("A legutóbbi letöltésből maradt még \(model.stats.total - model.stats.finished) videó.")) {
                Button(tr("Folytatás")) { model.resume() }.buttonStyle(.borderedProminent)
            }
        case .waiting(let message, let until):
            TimelineView(.periodic(from: .now, by: 1)) { t in
                Banner(symbol: "hourglass", color: .orange,
                       text: tr("\(message) A letöltés magától folytatódik \(Fmt.duration(max(0, until.timeIntervalSince(t.date)))) múlva.")) {
                    Button(tr("Folytatás most")) { model.resume() }
                }
            }
        case .offline:
            Banner(symbol: "wifi.slash", color: .orange, text: tr("Nincs internetkapcsolat. Amint visszajön, a letöltés magától folytatódik.")) { EmptyView() }
        case .problem(let m):
            Banner(symbol: "exclamationmark.triangle.fill", color: .orange, text: m.text) { Button(tr("Folytatás")) { model.resume() } }
        case .user, nil: EmptyView()
        }
    }
}

struct EmptyState: View {
    // Nyelvváltáskor ettől rajzolódik újra.
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "play.rectangle.on.rectangle.fill").font(.system(size: 54)).foregroundStyle(Theme.accent)
            Text(tr("Illessz be egy YouTube-linket, és nyomj Entert")).font(.title2.weight(.semibold))
            VStack(alignment: .leading, spacing: 10) {
                hint("play.rectangle.fill", tr("Videó"), tr("egy videó letöltése"))
                hint("list.and.film", tr("Lejátszási lista"), tr("a lista összes videója sorban, saját mappába"))
                hint("person.crop.rectangle.stack.fill", tr("Csatorna"), tr("a csatorna összes videója, saját mappába"))
            }
        }
    }

    private func hint(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).foregroundStyle(.secondary).frame(width: 26)
            Text(title).fontWeight(.medium) + Text(" – \(text)").foregroundColor(.secondary)
        }
    }
}

struct StatusBar: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject var live: AppModel.LiveStats

    var body: some View {
        let s = live.value
        HStack(spacing: 14) {
            if model.flags.hasQueued {
                Button { model.togglePause() } label: {
                    Label(model.pause == nil ? tr("Szünet") : tr("Folytatás"), systemImage: model.pause == nil ? "pause.fill" : "play.fill").frame(minWidth: 84)
                }
                .controlSize(.large)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(headline(s)).fontWeight(.semibold).layoutPriority(1)
                    Spacer(minLength: 0)
                    // Szűk helyen a kevésbé fontos adatok maradnak el, a sebesség és a hátralévő idő nem.
                    ViewThatFits(in: .horizontal) {
                        Text(details(s, from: 0))
                        Text(details(s, from: 1))
                        Text(details(s, from: 2))
                    }
                    .foregroundStyle(.secondary)
                }
                .monospacedDigit().lineLimit(1)
                Bar(fraction: s.fraction, height: 6, color: s.total > 0 && s.finished == s.total ? .green : Theme.accent)
            }
            if let free = s.free {
                let short = s.remainingBytes.map { $0 > free } ?? false
                VStack(alignment: .trailing, spacing: 1) {
                    Text(tr("Szabad hely")).font(.caption).foregroundStyle(.secondary)
                    Text(Fmt.bytes(free)).monospacedDigit().fontWeight(.medium).foregroundStyle(short ? .orange : .primary)
                }
                .help(short ? tr("A hátralévő videók becsült mérete nagyobb, mint a szabad hely.") : tr("Szabad hely a letöltési mappa meghajtóján"))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
    }

    private func headline(_ s: AppModel.Stats) -> String {
        var p = [tr("\(s.finished) / \(s.total) videó"), Fmt.percent(s.fraction)]
        if s.failed > 0 { p.append(tr("\(s.failed) hibás")) }
        if model.pause == .user { p.append(tr("szüneteltetve")) }
        return p.joined(separator: " · ")
    }

    private func details(_ s: AppModel.Stats, from level: Int) -> String {
        var p: [String] = []
        if s.bytes > 0, level < 1 { p.append(tr("\(Fmt.bytes(s.bytes)) letöltve")) }
        if let r = s.remainingBytes, r > 0, level < 2 { p.append(tr("kb. \(Fmt.bytes(r)) hátravan")) }
        if s.speed > 0 { p.append(Fmt.speed(s.speed)) }
        if let e = s.eta { p.append(tr("még kb. \(Fmt.duration(e))")) }
        return p.joined(separator: " · ")
    }
}
