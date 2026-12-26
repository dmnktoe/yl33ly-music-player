import LibraryStore
import SwiftUI
import Tokens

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

public struct ArtistChip: View {
    let name: String
    let detail: String
    let coverID: String?
    let covers: CoverArtCache
    let side: CGFloat

    @State private var isHovered = false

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
                    .underline(isHovered)
                    .font(CardFont.title)
                    .foregroundStyle(.primary)
                Text(verbatim: detail)
                    .font(CardFont.detail)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .lineLimit(1)
        }
        .frame(width: side + Spacing.m)
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        #if os(macOS)
        .pointerStyle(.link)
        #endif
        .accessibilityElement(children: .combine)
    }
}
