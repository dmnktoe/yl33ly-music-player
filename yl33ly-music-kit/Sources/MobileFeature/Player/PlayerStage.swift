#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct PlayerStage<Controls: View>: View {
    let coverID: String?
    let covers: CoverArtCache
    let isPlaying: Bool
    let controls: Controls

    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var palette = ArtworkPalette.neutral
    @AppStorage(SettingsKey.mobilePlayerBackground, store: AppProfile.defaults) private var background = PlayerBackground.colors

    init(coverID: String?, covers: CoverArtCache, isPlaying: Bool, @ViewBuilder controls: () -> Controls) {
        self.coverID = coverID
        self.covers = covers
        self.isPlaying = isPlaying
        self.controls = controls()
    }

    var body: some View {
        Group {
            if sizeClass == .regular || verticalSizeClass == .compact {
                wideLayout
            } else {
                narrowLayout
            }
        }
        .background { backdrop }
        .task(id: coverID) {
            guard let coverID, let image = try? await covers.image(id: coverID, size: .large) else {
                if !Task.isCancelled { palette = .neutral }
                return
            }
            let extracted = await ArtworkPalette.extract(from: image)
            guard !Task.isCancelled else { return }
            palette = extracted
        }
    }

    @ViewBuilder
    private var backdrop: some View {
        switch background {
        case .colors:
            ArtworkBackground(palette: palette)
        case .artwork:
            BlurredArtworkBackground(coverID: coverID, covers: covers)
        case .black:
            Color.black
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
    }

    private var narrowLayout: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                heroGlow
                    .frame(width: proxy.size.width, height: (proxy.size.width + proxy.safeAreaInsets.top) * StageMetric.glowReach)
                    .clipped()
                    .ignoresSafeArea(edges: .top)
                heroArtwork
                    .frame(width: proxy.size.width, height: proxy.size.width + proxy.safeAreaInsets.top)
                    .clipped()
                    .ignoresSafeArea(edges: .top)
                VStack(spacing: Spacing.xl) {
                    Spacer(minLength: 0)
                    controls
                }
                .padding(.horizontal, Spacing.xl)
                .padding(.bottom, Spacing.l)
            }
        }
    }

    private var wideLayout: some View {
        HStack(spacing: Spacing.xxl) {
            CoverView(id: coverID, size: .large, covers: covers)
                .clipShape(.rect(cornerRadius: Radius.artwork))
                .elevation(.artwork)
                .scaleEffect(isPlaying ? 1 : StageMetric.pausedScale)
                .animation(Motion.quick, value: isPlaying)
                .accessibilityHidden(true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(spacing: Spacing.xl) {
                Spacer(minLength: 0)
                controls
                Spacer(minLength: 0)
            }
            .frame(maxWidth: StageMetric.controlsWidth)
        }
        .padding(Spacing.xxl)
    }

    private var heroArtwork: some View {
        CoverView(id: coverID, size: .large, covers: covers)
            .scaledToFill()
            .mask { StageMetric.fade(from: StageMetric.fadeStart) }
            .accessibilityHidden(true)
    }

    private var heroGlow: some View {
        CoverView(id: coverID, size: .large, covers: covers)
            .scaledToFill()
            .blur(radius: StageMetric.glowBlur, opaque: true)
            .opacity(StageMetric.glowOpacity)
            .mask { StageMetric.fade(from: StageMetric.glowFadeStart) }
            .accessibilityHidden(true)
    }
}

private enum StageMetric {
    static let controlsWidth = CoverMetric.heroMaximum + 2 * Spacing.xxl
    static let fadeStart = 0.45
    static let fadeSteps = 12
    static let glowReach = 1.45
    static let glowFadeStart = 0.35
    static let glowBlur: CGFloat = 60
    static let glowOpacity = 0.7
    static let pausedScale = 0.86

    static func fade(from start: Double) -> LinearGradient {
        let steps = (0...fadeSteps).map { step in
            let progress = Double(step) / Double(fadeSteps)
            let eased = progress * progress * (3 - 2 * progress)
            return Gradient.Stop(color: .black.opacity(1 - eased), location: start + (1 - start) * progress)
        }
        return LinearGradient(stops: [.init(color: .black, location: 0)] + steps, startPoint: .top, endPoint: .bottom)
    }
}
#endif
