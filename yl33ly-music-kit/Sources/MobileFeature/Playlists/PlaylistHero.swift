#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct PlaylistHero: View {
    struct Badge {
        let title: LocalizedStringKey
        let systemImage: String
    }

    let title: String
    var badge: Badge?
    let details: String
    let coverIDs: [String]
    let trackIDs: [String]
    let session: AppModel.Session
    let frame: PlaylistHeroFrame

    @State private var coverAccent: CoverAccent?
    @State private var washes: [Color] = []
    @State private var shownCover = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(SettingsKey.mobileStillArtwork, store: AppProfile.defaults) private var holdsStill = false

    private struct Cycle: Equatable {
        var coverIDs: [String]
        var isRunning: Bool
    }

    private var playback: Playback { session.playback }

    var body: some View {
        let isCurrent = playback.isPlaying(fromAnyOrderOf: trackIDs)
        VStack(alignment: .leading, spacing: Spacing.l) {
            headline
            PlayShuffleButtons(
                emphasis: .tinted(accentColor),
                isPlaying: isCurrent && playback.isPlaying,
                play: { if isCurrent { playback.togglePlayPause() } else { playback.playInOrder(trackIDs) } },
                shuffle: { playback.playShuffled(trackIDs) }
            )
            .frame(maxWidth: Self.buttonsMaxWidth)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, SmartListHeroMetrics.margin)
        .padding(.top, frame.headlineOffset)
        .padding(.bottom, Spacing.l)
        .background(alignment: .top) { stage }
        .background(alignment: .top) {
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 0)
                .heroWash(washes)
                .padding(.top, frame.height * Self.washStart)
        }
        .tint(accentColor)
        .animation(Motion.standard, value: coverAccent)
        .task(id: coverIDs.first) {
            guard let id = coverIDs.first,
                  let image = try? await session.covers.image(id: id, size: .large) else { return }
            let accent = await CoverAccent.extract(from: image)
            guard !Task.isCancelled else { return }
            coverAccent = accent
        }
        .task(id: coverIDs) {
            let resolved = await loadWashes()
            guard !Task.isCancelled else { return }
            washes = resolved
        }
        .task(id: Cycle(coverIDs: coverIDs, isRunning: !reduceMotion && !holdsStill && !frame.isPast)) {
            guard coverIDs.count > 1, !reduceMotion, !holdsStill, !frame.isPast else { return }
            while (try? await Task.sleep(for: Self.coverDuration)) != nil {
                withAnimation(Self.coverFade) { shownCover += 1 }
            }
        }
    }

    private var headline: some View {
        let topInset = frame.topInset
        return VStack(alignment: .leading, spacing: Spacing.xs) {
            if let badge {
                Label(badge.title, systemImage: badge.systemImage)
                    .labelIconToTitleSpacing(Spacing.xs)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text(verbatim: title)
                .font(.largeTitle.weight(.bold))
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .minimumScaleFactor(Self.titleMinimumScale)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: details)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .visualEffect { content, proxy in
            let distance = proxy.frame(in: .scrollView(axis: .vertical)).minY - topInset
            return content.opacity(min(max(distance / Self.headlineFade + 1, 0), 1))
        }
    }

    // MARK: Artwork

    private var stage: some View {
        let height = frame.height
        let topInset = frame.topInset
        let isStill = reduceMotion
        return ZStack {
            artwork
            artwork
                .blur(radius: Self.meltRadius, opaque: true)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: Self.barMeltStart),
                            .init(color: .clear, location: Self.barMeltEnd),
                            .init(color: .clear, location: Self.meltStart),
                            .init(color: .black, location: Self.meltEnd)
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                }
        }
        .frame(height: height)
        .clipped()
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .black, location: Self.fadeStart),
                    .init(color: .black.opacity(Self.fadeMiddleShare), location: Self.fadeMiddle),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
        .visualEffect { content, proxy in
            let y = proxy.frame(in: .scrollView(axis: .vertical)).minY
            let progress = min(max(-y / height, 0), 1)
            return content
                .scaleEffect(y > 0 ? (height + y) / height : 1, anchor: .top)
                .blur(radius: isStill ? 0 : progress * Self.scrollRadius)
                .opacity(1 - progress * Self.scrollFade)
                .offset(y: y > 0 ? -y : (isStill ? 0 : -y * Self.parallax))
        }
        .padding(.top, -topInset)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var artwork: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            ForEach(Array(coverIDs.enumerated()), id: \.element) { index, id in
                Color.clear
                    .overlay {
                        CoverView(id: id, size: .large, covers: session.covers)
                            .aspectRatio(contentMode: .fill)
                    }
                    .clipped()
                    .opacity(index == shownCover % coverIDs.count ? 1 : 0)
            }
        }
    }

    // MARK: Colours

    private var accentColor: Color {
        switch coverAccent {
        case .color(let color, _): color
        case .monochrome: Color.primary
        case nil: Palette.accent
        }
    }

    private func loadWashes() async -> [Color] {
        var images: [CGImage] = []
        for id in coverIDs {
            if let image = try? await session.covers.image(id: id, size: .large) { images.append(image) }
        }
        return await CoverAccent.washes(from: images)
    }

    private static let coverDuration: Duration = .seconds(7)
    private static let coverFade: Animation = .easeInOut(duration: 1.6)
    private static let washStart: CGFloat = 0.8
    private static let buttonsMaxWidth: CGFloat = 520
    private static let titleTracking: CGFloat = -0.6
    private static let titleMinimumScale: CGFloat = 0.7
    private static let meltRadius: CGFloat = 28
    private static let barMeltStart: CGFloat = 0.1
    private static let barMeltEnd: CGFloat = 0.24
    private static let meltStart: CGFloat = 0.42
    private static let meltEnd: CGFloat = 0.72
    private static let fadeStart: CGFloat = 0.5
    private static let fadeMiddle: CGFloat = 0.78
    private static let fadeMiddleShare = 0.4
    private nonisolated static let headlineFade: CGFloat = 28
    private nonisolated static let parallax: CGFloat = 0.45
    private nonisolated static let scrollRadius: CGFloat = 18
    private nonisolated static let scrollFade = 0.6
}

nonisolated struct PlaylistHeroFrame: Equatable {
    var size = CGSize.zero
    var topInset: CGFloat = 0
    var isPast = false

    var height: CGFloat {
        guard size.width > 0 else { return Self.fallbackHeight }
        return min(size.width, size.height * Self.heightShare)
    }

    var headlineOffset: CGFloat { max(height - topInset - Self.titleOverlap, 0) }

    private static let titleOverlap: CGFloat = 76
    private static let heightShare: CGFloat = 0.44
    private static let fallbackHeight: CGFloat = 400
}

private struct PlaylistHeroBar: ViewModifier {
    let title: String
    let hasHero: Bool
    @Binding var frame: PlaylistHeroFrame

    private var isPastHero: Bool { frame.isPast }

    func body(content: Content) -> some View {
        let threshold = frame.headlineOffset + Self.titleDelay
        content
            .scrollEdgeEffectStyle(.soft, for: .top)
            .scrollEdgeEffectHidden(hasHero && !isPastHero, for: .top)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > threshold
            } action: { _, isPast in
                frame.isPast = isPast
            }
            .onGeometryChange(for: PlaylistHeroFrame.self) { proxy in
                let insets = proxy.safeAreaInsets
                return PlaylistHeroFrame(
                    size: CGSize(width: proxy.size.width, height: proxy.size.height + insets.top + insets.bottom),
                    topInset: insets.top
                )
            } action: { measured in
                frame.size = measured.size
                frame.topInset = measured.topInset
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HeroBarTitle(title: title, isShown: !hasHero || isPastHero)
                }
            }
    }

    private static let titleDelay: CGFloat = 20
}

extension View {
    func playlistHeroBar(title: String, hasHero: Bool, frame: Binding<PlaylistHeroFrame>) -> some View {
        modifier(PlaylistHeroBar(title: title, hasHero: hasHero, frame: frame))
    }
}
#endif
