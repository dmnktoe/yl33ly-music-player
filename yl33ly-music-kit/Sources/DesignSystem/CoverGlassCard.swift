import LibraryStore
import SwiftUI
import Tokens

public struct CoverGlassCard: ViewModifier {
    let coverIDs: [String?]
    let shown: Int
    let covers: CoverArtCache

    @Environment(\.colorScheme) private var colorScheme

    public init(coverID: String?, covers: CoverArtCache) {
        self.init(coverIDs: [coverID], shown: 0, covers: covers)
    }

    public init(coverIDs: [String?], shown: Int, covers: CoverArtCache) {
        self.coverIDs = coverIDs.isEmpty ? [nil] : coverIDs
        self.shown = shown
        self.covers = covers
    }

    public func body(content: Content) -> some View {
        content
            .foregroundStyle(text, text.opacity(Emphasis.secondaryOnArtwork))
            .glassEffect(.clear.tint(shade.opacity(Self.glassShade)), in: shape)
            .background { backdrop.clipShape(shape) }
            .contentShape(shape)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }

    private var isLight: Bool { colorScheme == .light }
    private var text: Color { isLight ? .black : .white }
    private var shade: Color { isLight ? .white : .black }

    private var backdrop: some View {
        shade
            .overlay {
                ForEach(Array(coverIDs.enumerated()), id: \.offset) { index, id in
                    CoverView(id: id, size: .grid, covers: covers)
                        .aspectRatio(1, contentMode: .fill)
                        .saturation(Self.saturation)
                        .scaleEffect(Self.scale)
                        .blur(radius: Self.blur, opaque: true)
                        .opacity(index == 0 || index == shown ? 1 : 0)
                        .animation(.smooth(duration: Self.fade), value: shown)
                }
            }
            .overlay {
                LinearGradient(
                    colors: [
                        shade.opacity(isLight ? Self.lightLeadingShade : Self.leadingShade),
                        shade.opacity(isLight ? Self.lightTrailingShade : Self.trailingShade),
                    ],
                    startPoint: .leading, endPoint: .trailing
                )
            }
            .accessibilityHidden(true)
    }

    private static let glassShade = 0.12
    private static let fade = 0.8
    private static let scale: CGFloat = 1.3
    private static let blur: CGFloat = 90
    private static let saturation = 0.85
    private static let leadingShade = 0.65
    private static let trailingShade = 0.5
    private static let lightLeadingShade = 0.65
    private static let lightTrailingShade = 0.5
}

public struct GlassPlayButton: View {
    let isPlaying: Bool
    let label: Text
    let diameter: CGFloat
    let action: () -> Void

    public init(isPlaying: Bool, label: Text, diameter: CGFloat, action: @escaping () -> Void) {
        self.isPlaying = isPlaying
        self.label = label
        self.diameter = diameter
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            PlayPauseIcon(isPlaying: isPlaying)
                .font(.system(size: diameter * Self.symbolShare, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: diameter, height: diameter)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
#if os(macOS)
        .pointerStyle(.link)
        .help(label)
#endif
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel(label)
    }

    private static let symbolShare: CGFloat = 0.38
}
