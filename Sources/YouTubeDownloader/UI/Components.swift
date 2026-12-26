import SwiftUI

enum Theme {
    static let accent = Color(red: 0.90, green: 0.16, blue: 0.20)
    static let card = Color(nsColor: .controlBackgroundColor)
    static let line = Color(nsColor: .separatorColor)
}

/// Bélyegképek közös gyorsítótárral, hogy görgetéskor ne villogjanak. A megjelenített méretre kicsinyítve tároljuk őket.
@MainActor
final class ThumbCache {
    static let shared = ThumbCache()
    private let cache: NSCache<NSString, NSImage> = { let c = NSCache<NSString, NSImage>(); c.countLimit = 1000; return c }()
    private var tasks: [String: Task<NSImage?, Never>] = [:]

    private func key(_ url: URL, _ width: CGFloat) -> String { "\(Int(width))|\(url.absoluteString)" }

    func cached(_ url: URL, width: CGFloat) -> NSImage? { cache.object(forKey: key(url, width) as NSString) }

    func load(_ url: URL, width: CGFloat) async -> NSImage? {
        if let image = cached(url, width: width) { return image }
        let key = key(url, width)
        let task = tasks[key] ?? Task.detached(priority: .utility) {
            guard let (data, response) = try? await URLSession.shared.data(from: url),
                  (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return Self.shrink(data, to: width)
        }
        tasks[key] = task
        let image = await task.value
        tasks[key] = nil
        if let image { cache.setObject(image, forKey: key as NSString) }
        return image
    }

    nonisolated private static func shrink(_ data: Data, to width: CGFloat) -> NSImage? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceShouldCacheImmediately: true,
                       kCGImageSourceThumbnailMaxPixelSize: Int(width * 2)] as [CFString: Any]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: image, size: .zero)
    }
}

struct Thumb: View {
    let url: URL
    let width: CGFloat
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            if let image = image ?? ThumbCache.shared.cached(url, width: width) {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "play.rectangle.fill")
                    .font(.system(size: width * 0.22))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: width, height: (width * 9 / 16).rounded())
        .clipShape(RoundedRectangle(cornerRadius: width > 120 ? 8 : 5, style: .continuous))
        .task(id: url) {
            // Gyors görgetésnél az átsuhanó sorok képét nem töltjük le.
            if ThumbCache.shared.cached(url, width: width) == nil { try? await Task.sleep(for: .milliseconds(120)) }
            if !Task.isCancelled { image = await ThumbCache.shared.load(url, width: width) }
        }
        .accessibilityHidden(true)
    }
}

/// Szándékosan nincs animálva: másodpercenként négy apró lépésnél nem látszana, mégis megduplázná a processzorterhelést.
struct Bar: View {
    let fraction: Double
    var height: CGFloat = 6
    var color: Color = Theme.accent

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule().fill(color)
                    .frame(width: fraction <= 0 ? 0 : max(height, g.size.width * min(1, fraction)))
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(tr("Folyamat"))
        .accessibilityValue(Fmt.percent(fraction))
    }
}

struct StatCell: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(.body, design: .rounded).weight(.semibold)).monospacedDigit().lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct IconButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    init(_ symbol: String, _ help: String, action: @escaping () -> Void) {
        self.symbol = symbol; self.help = help; self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).frame(width: 22, height: 22).contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help(help)
        .accessibilityLabel(help)
    }
}

/// Egysoros értesítés a lista fölött.
struct Banner<Actions: View>: View {
    let symbol: String
    let color: Color
    let text: String
    @ViewBuilder let actions: Actions

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).foregroundStyle(color).font(.title3)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 12)
            actions
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
