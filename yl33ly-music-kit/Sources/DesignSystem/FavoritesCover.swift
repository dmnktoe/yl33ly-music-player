import LibraryStore
import SwiftUI
import Tokens

public struct FavoritesCover: View {
    let coverID: String?
    let covers: CoverArtCache
    let side: CGFloat
    let label: String
    let play: () -> Void

    public init(coverID: String?, covers: CoverArtCache, side: CGFloat, label: String, play: @escaping () -> Void) {
        self.coverID = coverID
        self.covers = covers
        self.side = side
        self.label = label
        self.play = play
    }

    public var body: some View {
        Button(action: play) {
            CoverView(id: coverID, size: .large, covers: covers)
                .frame(width: side, height: side)
                .clipShape(shape)
                .overlay { shape.strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline) }
                .elevation(.tile)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
    }

    private static let edgeOpacity = 0.14
}

public struct CoverMedal: View {
    public enum Kind: Hashable, Sendable {
        case rank(Int)
        case symbol(String, Color)
    }

    let kind: Kind
    let side: CGFloat

    public init(_ kind: Kind, side: CGFloat) {
        self.kind = kind
        self.side = side
    }

    public var body: some View {
        glyph
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(Self.glyphShade), radius: 1, y: 1)
            .frame(width: side, height: side)
            .background {
                Circle()
                    .fill(metal)
                    .overlay {
                        Circle().fill(LinearGradient(
                            colors: [.white.opacity(Self.sheen), .clear, .black.opacity(Self.shade)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ))
                    }
            }
            .elevation(.control)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        switch kind {
        case .rank(let rank):
            Text(verbatim: rank.formatted())
                .font(.system(size: side * Self.numeralScale, weight: .bold, design: .rounded))
        case .symbol(let name, _):
            Image(systemName: name)
                .font(.system(size: side * Self.symbolScale, weight: .bold))
        }
    }

    private var metal: Color {
        switch kind {
        case .rank(1): Palette.rankGold
        case .rank(2): Palette.rankSilver
        case .rank: Palette.rankBronze
        case .symbol(_, let color): color
        }
    }

    private static let numeralScale = 0.5
    private static let symbolScale = 0.42
    private static let glyphShade = 0.25
    private static let sheen = 0.3
    private static let shade = 0.14
}

public struct CoverGlow: View {
    let coverIDs: [String?]
    let covers: CoverArtCache
    let side: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    public init(coverIDs: [String?], covers: CoverArtCache, side: CGFloat) {
        self.coverIDs = coverIDs
        self.covers = covers
        self.side = side
    }

    public var body: some View {
        ZStack {
            ForEach(Array(coverIDs.prefix(Self.offsets.count).enumerated()), id: \.offset) { index, id in
                CoverView(id: id, size: .thumbnail, covers: covers)
                    .frame(width: side, height: side)
                    .clipShape(.circle)
                    .blur(radius: side * Self.blurShare)
                    .offset(x: side * Self.offsets[index])
            }
        }
        .frame(width: side, height: side)
        .saturation(colorScheme == .dark ? Self.darkSaturation : Self.lightSaturation)
        .brightness(colorScheme == .dark ? 0 : Self.lightLift)
        .opacity(colorScheme == .dark ? Self.darkOpacity : Self.lightOpacity)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private static let offsets: [CGFloat] = [0, -0.5, 0.5]
    private static let blurShare: CGFloat = 0.2
    private static let darkSaturation = 1.6
    private static let lightSaturation = 2.2
    private static let lightLift = 0.3
    private static let lightOpacity = 0.45
    private static let darkOpacity = 0.6
}

public struct ArtistChip: View {
    let name: String
    let detail: String
    let coverID: String?
    let covers: CoverArtCache
    let side: CGFloat

    public init(name: String, detail: String, coverID: String?, covers: CoverArtCache, side: CGFloat) {
        self.name = name
        self.detail = detail
        self.coverID = coverID
        self.covers = covers
        self.side = side
    }

    public var body: some View {
        VStack(spacing: Spacing.s) {
            ArtistImage(id: coverID, size: .grid, covers: covers)
                .frame(width: side, height: side)
                .elevation(.tile)
            VStack(spacing: 1) {
                Text(verbatim: name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                Text(verbatim: detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .lineLimit(1)
        }
        .frame(width: side + Spacing.m)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
