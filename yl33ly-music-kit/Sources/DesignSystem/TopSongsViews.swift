import LibraryStore
import SwiftUI
import Tokens

public struct PlayCountBadge: View {
    let count: Int

    public init(count: Int) {
        self.count = count
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "play.fill")
                .imageScale(.small)
            Text(verbatim: count.formatted())
        }
        .font(.caption.weight(.semibold))
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .background(.fill.tertiary, in: .capsule)
    }
}

public struct RankedArtistRow: View {
    let rank: Int
    let name: String
    let plays: Int
    let coverID: String?
    let covers: CoverArtCache

    public init(rank: Int, name: String, plays: Int, coverID: String?, covers: CoverArtCache) {
        self.rank = rank
        self.name = name
        self.plays = plays
        self.coverID = coverID
        self.covers = covers
    }

    public var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(.title3.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(rank <= Self.highlightedRanks ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .frame(width: Self.rankWidth, alignment: Self.rankAlignment)
            ArtistImage(id: coverID, size: .thumbnail, covers: covers)
                .frame(width: Self.imageSide, height: Self.imageSide)
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            Text(verbatim: name)
                .font(.body)
                .lineLimit(1)
            Spacer(minLength: Spacing.s)
            PlayCountBadge(count: plays)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(rank), \(name), \(Formats.playCount(plays))"))
    }

    #if os(macOS)
    private static let highlightedRanks = 3
    private static let rankWidth: CGFloat = 32
    private static let rankAlignment = Alignment.trailing
    private static let imageSide: CGFloat = 44
    #else
    private static let highlightedRanks = 1
    private static let rankWidth: CGFloat = 36
    private static let rankAlignment = Alignment.center
    private static let imageSide: CGFloat = 48
    #endif
}

public struct PodiumTile: View {
    let rank: Int
    let title: String
    let detail: String
    let coverID: String?
    let covers: CoverArtCache
    let side: CGFloat
    let medal: CGFloat

    public init(
        rank: Int, title: String, detail: String, coverID: String?, covers: CoverArtCache, side: CGFloat, medal: CGFloat
    ) {
        self.rank = rank
        self.title = title
        self.detail = detail
        self.coverID = coverID
        self.covers = covers
        self.side = side
        self.medal = medal
    }

    public var body: some View {
        VStack(spacing: Spacing.s) {
            CoverView(id: coverID, size: rank == 1 ? .large : .grid, covers: covers)
                .frame(width: side, height: side)
                .clipShape(shape)
                .overlay { shape.strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline) }
                .elevation(rank == 1 ? .artwork : .tile)
                .padding(.bottom, medal / 2)
            VStack(spacing: Spacing.xxs) {
                Text(verbatim: title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(verbatim: detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .lineLimit(1)
            .frame(width: side)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(rank), \(title), \(detail)"))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: rank == 1 ? Radius.artwork : Radius.tile, style: .continuous)
    }

    private static let edgeOpacity = 0.14
}

extension View {
    public func podiumMedal(rank: Int, tile: CGFloat, medal: CGFloat) -> some View {
        overlay(alignment: .top) {
            CoverMedal(.rank(rank), side: medal)
                .offset(y: tile - medal / 2)
                .allowsHitTesting(false)
        }
    }
}
