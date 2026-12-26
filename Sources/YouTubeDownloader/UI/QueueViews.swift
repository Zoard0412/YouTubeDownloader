import SwiftUI

/// A most töltődő videó részletes állapota.
struct ActiveCard: View {
    @ObservedObject var item: VideoItem
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Thumb(url: item.thumbnail, width: 192)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title).font(.headline).lineLimit(2)
                        Text(subtitle).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Text(item.state == .preparing ? "…" : Fmt.percent(item.progress.fraction))
                        .font(.system(size: 30, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(Theme.accent)
                        .fixedSize()
                    IconButton("xmark.circle.fill", tr("Videó kihagyása")) { model.skip(item) }
                        .foregroundStyle(.secondary)
                        .padding(.top, 6)
                }
                Spacer(minLength: 8)
                Bar(fraction: item.progress.fraction, height: 8)
                Text(phase).font(.caption).foregroundStyle(item.note == nil ? Color.secondary : .orange).padding(.top, 5)
                Spacer(minLength: 8)
                HStack(spacing: 12) {
                    StatCell(label: tr("Letöltve"), value: item.progress.downloaded > 0 ? Fmt.bytes(item.progress.downloaded) : "–")
                    StatCell(label: tr("Teljes méret"), value: item.progress.total > 0 ? (item.progress.totalIsEstimate ? tr("kb. \(Fmt.bytes(item.progress.total))") : Fmt.bytes(item.progress.total)) : "–")
                    StatCell(label: tr("Sebesség"), value: Fmt.speed(item.progress.speed))
                    StatCell(label: tr("Hátralévő idő"), value: item.progress.phase == .finishing ? "–" : item.progress.eta.map(Fmt.duration) ?? "–")
                }
            }
            .frame(minHeight: 124)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.line, lineWidth: 0.5))
    }

    private var subtitle: String {
        var parts = [item.channel, item.duration.map(Fmt.clock), item.formatText.isEmpty ? nil : item.formatText].compactMap { $0 }
        if let job = item.job, job.kind == .playlist { parts.insert(tr("\(job.title) (\(item.index). videó)"), at: 0) }
        return parts.isEmpty ? " " : parts.joined(separator: " · ")
    }

    private var phase: String {
        let quality = item.job?.quality
        if let note = item.note { return note.text }
        if model.pause != nil { return tr("Leállítás…") }
        if item.state == .preparing { return tr("Videó adatainak lekérése…") }
        switch item.progress.phase {
        case .video: return quality?.isAudio == true ? tr("Hang letöltése") : tr("Kép letöltése")
        case .audio: return tr("Hang letöltése")
        case .finishing:
            switch quality {
            case .audioMP3: return tr("Átalakítás MP3-ba…")
            case .audioBest, .audioM4A: return tr("Hangfájl elkészítése…")
            default: return tr("Kép és hang összefűzése…")
            }
        }
    }
}

/// Egy videó állapota a sor végén.
struct ItemStatus: View {
    @ObservedObject var item: VideoItem
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 6) {
            switch item.state {
            case .queued:
                if item.progress.fraction > 0 {
                    Text(tr("\(Fmt.percent(item.progress.fraction)) – félbehagyva")).foregroundStyle(.secondary)
                } else {
                    Text(tr("Várakozik")).foregroundStyle(.tertiary)
                }
                IconButton("xmark", tr("Videó kihagyása")) { model.skip(item) }.foregroundStyle(.tertiary)
            case .preparing:
                ProgressView().controlSize(.small)
                Text(tr("Előkészítés")).foregroundStyle(.secondary)
            case .downloading:
                Bar(fraction: item.progress.fraction, height: 4).frame(width: 80)
                Text(Fmt.percent(item.progress.fraction)).monospacedDigit().foregroundStyle(Theme.accent).frame(width: 42, alignment: .trailing)
            case .done(_, let size):
                Text([item.formatText.components(separatedBy: " · ").first ?? "", Fmt.bytes(size)].filter { !$0.isEmpty }.joined(separator: " · "))
                    .monospacedDigit().foregroundStyle(.secondary)
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityLabel(tr("Kész"))
                IconButton("play.fill", tr("Lejátszás")) { model.play(item) }.foregroundStyle(.secondary)
                IconButton("folder", tr("Megjelenítés a Finderben")) { model.reveal(item) }.foregroundStyle(.secondary)
            case .failed(let message):
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text(message.text).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.trailing).help(item.detail.isEmpty ? message.text : item.detail)
                IconButton("arrow.clockwise", tr("Újrapróbálás")) { model.requeue(item) }.foregroundStyle(.secondary)
            case .skipped(let message):
                Image(systemName: "minus.circle").foregroundStyle(.tertiary)
                Text(message.text).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.trailing)
                IconButton("arrow.clockwise", tr("Letöltés mégis")) { model.requeue(item) }.foregroundStyle(.secondary)
            }
        }
        .font(.callout)
    }
}

struct ItemMenu: View {
    let item: VideoItem
    @ObservedObject var model: AppModel

    var body: some View {
        if item.file != nil {
            Button(tr("Lejátszás")) { model.play(item) }
            Button(tr("Megjelenítés a Finderben")) { model.reveal(item) }
            Button(tr("Letöltés újra")) { model.requeue(item) }
        } else if item.state.isFinished {
            Button(tr("Újrapróbálás")) { model.requeue(item) }
        } else {
            Button(tr("Videó kihagyása")) { model.skip(item) }
        }
        Divider()
        Button(tr("Megnyitás a YouTube-on")) { NSWorkspace.shared.open(item.url) }
        Button(tr("Link másolása")) {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(item.url.absoluteString, forType: .string)
        }
        if !item.detail.isEmpty {
            Button(tr("Hiba részleteinek másolása")) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(item.detail, forType: .string)
            }
        }
    }
}

/// Önállóan hozzáadott videó sora.
struct SingleRow: View {
    @ObservedObject var job: Job
    @ObservedObject var item: VideoItem
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 12) {
            Thumb(url: item.thumbnail, width: 80)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).fontWeight(.medium).lineLimit(1)
                Text([job.quality.isAudio ? job.quality.shortTitle.text : nil, item.channel, item.duration.map(Fmt.clock)].compactMap { $0 }.joined(separator: " · "))
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 12)
            ItemStatus(item: item)
            IconButton("trash", tr("Levétel a listáról (a letöltött fájl megmarad)")) { model.remove(job) }.foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .contentShape(Rectangle())
        .contextMenu { ItemMenu(item: item, model: model) }
    }
}

/// Lejátszási lista vagy csatorna fejléce.
struct GroupHeader: View {
    @ObservedObject var job: Job
    @EnvironmentObject private var model: AppModel
    @State private var confirmRemove = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.easeOut(duration: 0.15)) { job.expanded.toggle() }
                model.scheduleSave()
            } label: {
                Image(systemName: "chevron.right")
                    .rotationEffect(.degrees(job.expanded ? 90 : 0))
                    .frame(width: 18, height: 30).contentShape(Rectangle())
            }
            .buttonStyle(.plain).foregroundStyle(.secondary)
            .disabled(job.items.isEmpty)
            .accessibilityLabel(job.expanded ? tr("Összecsukás") : tr("Kibontás"))

            Image(systemName: job.kind == .channel ? "person.crop.rectangle.stack.fill" : "list.and.film")
                .font(.title2).foregroundStyle(Theme.accent).frame(width: 34)

            VStack(alignment: .leading, spacing: 4) {
                Text(job.title).font(.headline).lineLimit(1)
                Text(subtitle).font(.callout).foregroundStyle(failed ? .orange : .secondary).lineLimit(2)
                if job.counts.total > 0 {
                    Bar(fraction: Double(job.counts.finished) / Double(job.counts.total), height: 4,
                        color: job.counts.remaining == 0 ? .green : Theme.accent)
                }
            }
            Spacer(minLength: 8)
            if case .listing = job.state { ProgressView().controlSize(.small) }
            if case .failed = job.state {
                Button(tr("Újra")) { model.retryListing(job) }
            } else if job.counts.failed > 0 {
                Button(tr("Hibásak újra")) { model.retryFailed(job) }
            }
            if job.state == .ready {
                IconButton("arrow.triangle.2.circlepath", tr("Új videók keresése")) { model.refresh(job) }.foregroundStyle(.secondary)
            }
            IconButton("folder", tr("Mappa megnyitása")) { model.openFolder(job.folder) }.foregroundStyle(.secondary)
            IconButton("trash", tr("Levétel a listáról (a letöltött fájlok megmaradnak)")) {
                if job.counts.remaining > 0 { confirmRemove = true } else { model.remove(job) }
            }
            .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .confirmationDialog(tr("Leveszed a listáról: \(job.title)?"), isPresented: $confirmRemove) {
            Button(tr("Levétel a listáról"), role: .destructive) { model.remove(job) }
            Button(tr("Mégse"), role: .cancel) {}
        } message: {
            Text(tr("Még \(job.counts.remaining) videó nem töltődött le. A már letöltött videók a mappában maradnak."))
        }
    }

    private var failed: Bool {
        if case .failed = job.state { return true }
        return false
    }

    private var subtitle: String {
        let kind = job.kind == .channel ? tr("Csatorna") : tr("Lejátszási lista")
        switch job.state {
        case .failed(let m): return m.text
        case .listing(let n): return "\(kind) · " + tr("videók keresése…") + (n > 0 ? " \(n)" : "")
        case .ready:
            var p = [kind, tr("\(job.counts.done) / \(job.counts.total) letöltve")]
            if job.counts.bytes > 0 { p.append(Fmt.bytes(job.counts.bytes)) }
            if job.counts.failed > 0 { p.append(tr("\(job.counts.failed) hibás")) }
            if job.counts.skipped > 0 { p.append(tr("\(job.counts.skipped) kihagyva")) }
            p.append(job.quality.shortTitle.text)
            return p.joined(separator: " · ")
        }
    }
}

struct GroupRow: View {
    let kind: Job.Kind
    @ObservedObject var item: VideoItem
    @EnvironmentObject private var model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            if kind == .playlist {
                Text("\(item.index)").monospacedDigit().font(.callout).foregroundStyle(.tertiary).frame(width: 34, alignment: .trailing)
            }
            Thumb(url: item.thumbnail, width: 56)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).lineLimit(1)
                let info = [item.tab == .videos ? nil : item.tab?.title.text, item.duration.map(Fmt.clock)].compactMap { $0 }.joined(separator: " · ")
                if !info.isEmpty { Text(info).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 12)
            ItemStatus(item: item)
        }
        .padding(.leading, kind == .playlist ? 8 : 42).padding(.trailing, 12).padding(.vertical, 5)
        .contentShape(Rectangle())
        .contextMenu { ItemMenu(item: item, model: model) }
    }
}

struct JobSection: View {
    @ObservedObject var job: Job

    var body: some View {
        if job.kind == .video {
            if let item = job.items.first { SingleRow(job: job, item: item) }
        } else {
            GroupHeader(job: job)
            if job.expanded {
                ForEach(job.items) { GroupRow(kind: job.kind, item: $0) }
            }
        }
    }
}
