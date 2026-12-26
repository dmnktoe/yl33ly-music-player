#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct PlaylistHeader: View {
    let kicker: String
    let title: String
    let trackIDs: [String]
    let session: AppModel.Session
    var tint: Color?

    @State private var artworkAccent = HeaderAccentState()
    @State private var washes: [Color] = []
    @AppStorage(SettingsKey.headerCoverColors, store: AppProfile.defaults) private var usesCoverColors = true

    static let artworkSide: CGFloat = 188
    static let buttonsWidth: CGFloat = 280
    static let titleTracking: CGFloat = -0.4
    static let height = artworkSide + DetailHeaderInsets.top + DetailHeaderInsets.bottom
    private static let sampledRows = 60

    private var playback: Playback { session.playback }

    private var rows: [TrackRow] { session.content.rows(for: trackIDs) }

    private var coverIDs: [String] {
        CompilationMosaic.tiles(PlaylistArtwork.coverIDs(of: rows.prefix(Self.sampledRows)))
    }

    private var details: String {
        let duration = rows.reduce(0) { $0 + $1.duration }
        return [Formats.songCount(rows.count), Formats.totalDuration(seconds: duration)].joined(separator: " · ")
    }

    var body: some View {
        let covers = coverIDs
        let takesCoverColors = usesCoverColors && tint == nil
        let accent = takesCoverColors ? artworkAccent.value(for: covers.first, covers: session.covers) : nil
        let accentColor = tint == nil ? HeaderAccents.color(accent) : Palette.accent
        let washes = HeaderAccents.cachedWashes(of: covers, covers: session.covers) ?? washes
        HStack(alignment: .bottom, spacing: Spacing.xxl) {
            PlaylistArtwork(coverIDs: covers, covers: session.covers)
                .frame(width: Self.artworkSide, height: Self.artworkSide)
                .clipShape(.rect(cornerRadius: Radius.artwork))
                .elevation(.artwork)
            PlaylistHeaderText(
                kicker: kicker, title: title, details: details, accent: accentColor,
                trackIDs: rows.map(\.id), playback: playback
            )
            Spacer(minLength: 0)
        }
        .modifier(DetailHeaderInsets())
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                if let tint {
                    TintMesh(tint)
                } else if usesCoverColors, let wash = washes.first {
                    TintMesh(wash, second: washes.dropFirst().first)
                        .transition(.opacity)
                }
            }
            .animation(Motion.quick, value: washes)
        }
        .task(id: covers.first) {
            guard tint == nil else { return }
            let resolved = await HeaderAccents.accent(of: covers.first, covers: session.covers)
            guard !Task.isCancelled else { return }
            artworkAccent.update(resolved, for: covers.first)
        }
        .task(id: covers) {
            guard tint == nil else { return }
            let resolved = await HeaderAccents.washes(of: covers, covers: session.covers)
            guard !Task.isCancelled else { return }
            self.washes = resolved
        }
    }
}

struct PlaylistHeaderText: View {
    let kicker: String
    let title: String
    let details: String
    let accent: Color
    let trackIDs: [String]
    let playback: Playback

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(kicker)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.largeTitle.weight(.bold))
                .tracking(PlaylistHeader.titleTracking)
                .lineLimit(2)
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)
            if !trackIDs.isEmpty {
                Text(details)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(minHeight: DetailHeaderInsets.metadataHeight)
                    .padding(.top, Spacing.xxs)
            }
            let isSource = playback.isPlaying(fromAnyOrderOf: trackIDs)
            PlayShuffleButtons(
                emphasis: .tinted(accent),
                isPlaying: isSource && playback.isPlaying,
                play: { isSource ? playback.togglePlayPause() : PagePlayback.play(trackIDs, with: playback) },
                shuffle: { PagePlayback.shuffle(trackIDs, with: playback) }
            )
            .animation(Motion.quick, value: accent)
            .frame(width: PlaylistHeader.buttonsWidth)
            .disabled(trackIDs.isEmpty)
            .padding(.top, Spacing.m)
        }
    }
}

struct DetailHeaderInsets: ViewModifier {
    var horizontal = Spacing.xl

    static let metadataHeight: CGFloat = 24
    static let top = Spacing.xl
    static let bottom = Spacing.l

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, horizontal)
            .padding(.top, Self.top)
            .padding(.bottom, Self.bottom)
    }
}

struct HeaderAccentState {
    private var coverID: String?
    private var accent: CoverAccent?

    func value(for id: String?, covers: CoverArtCache) -> CoverAccent? {
        if id == coverID, let accent { return accent }
        return HeaderAccents.cached(id, covers: covers)
    }

    mutating func update(_ accent: CoverAccent?, for id: String?) {
        guard id != coverID || accent != self.accent else { return }
        coverID = id
        self.accent = accent
    }
}

enum HeaderAccents {
    private struct Key: Hashable {
        let cache: ObjectIdentifier
        let coverID: String
    }

    private struct WashKey: Hashable {
        let cache: ObjectIdentifier
        let coverIDs: [String]
    }

    private static var known: [Key: CoverAccent] = [:]
    private static var knownWashes: [WashKey: [Color]] = [:]
    private static var pending: [Key: Task<CoverAccent?, Never>] = [:]

    static func color(_ accent: CoverAccent?) -> Color {
        if case .color(let color, _) = accent { return color }
        return .primary
    }

    static func cachedWashes(of coverIDs: [String], covers: CoverArtCache) -> [Color]? {
        knownWashes[WashKey(cache: ObjectIdentifier(covers), coverIDs: coverIDs)]
    }

    static func washes(of coverIDs: [String], covers: CoverArtCache) async -> [Color] {
        if let washes = cachedWashes(of: coverIDs, covers: covers) { return washes }
        let size: CoverSize = coverIDs.count == 4 ? .grid : .large
        let unique = Set(coverIDs)
        let images = await withTaskGroup(of: CGImage?.self) { group in
            for id in unique {
                group.addTask { await image(of: id, size: size, covers: covers) }
            }
            var images: [CGImage] = []
            for await image in group {
                if let image { images.append(image) }
            }
            return images
        }
        let washes = await CoverAccent.washes(from: images)
        if images.count == unique.count {
            if knownWashes.count >= 256, let oldest = knownWashes.keys.first { knownWashes.removeValue(forKey: oldest) }
            knownWashes[WashKey(cache: ObjectIdentifier(covers), coverIDs: coverIDs)] = washes
        }
        return washes
    }

    private static func image(of coverID: String, size: CoverSize, covers: CoverArtCache) async -> CGImage? {
        if let cached = covers.cachedImage(id: coverID, size: size) { return cached }
        return try? await covers.image(id: coverID, size: size)
    }

    static func cached(_ id: String?, covers: CoverArtCache) -> CoverAccent? {
        guard let id else { return nil }
        return known[Key(cache: ObjectIdentifier(covers), coverID: id)]
    }

    static func accent(of coverID: String?, covers: CoverArtCache) async -> CoverAccent? {
        guard let coverID else { return nil }
        let key = Key(cache: ObjectIdentifier(covers), coverID: coverID)
        if let accent = known[key] { return accent }
        if let task = pending[key] { return await task.value }
        let task = Task {
            guard let image = await image(of: coverID, size: .large, covers: covers) else { return nil as CoverAccent? }
            return await CoverAccent.extract(from: image)
        }
        pending[key] = task
        let result = await task.value
        pending[key] = nil
        if let result {
            if known.count >= 256, let oldest = known.keys.first { known.removeValue(forKey: oldest) }
            known[key] = result
        }
        return result
    }
}
extension View {
    func tintedHeader(_ tint: Color) -> some View {
        modifier(DetailHeaderInsets())
            .frame(height: PlaylistHeader.height)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { TintMesh(tint) }
    }

    func collapsible(isShown: Bool, height: CGFloat) -> some View {
        frame(height: height, alignment: .top)
            .offset(y: isShown ? 0 : -height * CollapsibleHeader.drift)
            .opacity(isShown ? 1 : 0)
            .frame(height: isShown ? height : 0, alignment: .top)
            .clipped()
            .allowsHitTesting(isShown)
            .accessibilityHidden(!isShown)
    }
}

enum CollapsibleHeader {
    static let drift: CGFloat = 0.3
    static let motion = Animation.smooth(duration: 0.38)
}
#endif
