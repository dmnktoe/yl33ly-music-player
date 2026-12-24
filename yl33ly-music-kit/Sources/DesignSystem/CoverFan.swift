import LibraryStore
import SwiftUI
import Tokens

public enum CoverFanMetric {
    public static func width(count: Int, side: CGFloat, spread: CGFloat = spreadShare) -> CGFloat {
        let depth = depth(of: max(count - 1, 0))
        let angle = depth * tilt * .pi / 180
        let scaled = side * (1 - depth * scaleStep)
        let reach = depth * side * spread + scaled * (cos(angle) / 2 + sin(angle))
        return 2 * max(reach, side / 2)
    }

    public static func spread(count: Int, side: CGFloat, width: CGFloat) -> CGFloat {
        let depth = depth(of: max(count - 1, 0))
        guard depth > 0 else { return spreadShare }
        let angle = depth * tilt * .pi / 180
        let scaled = side * (1 - depth * scaleStep)
        return max((width / 2 - scaled * (cos(angle) / 2 + sin(angle))) / (depth * side), 0)
    }

    public static func height(side: CGFloat) -> CGFloat {
        side + medal(side: side, isFront: true) / 2
    }

    public static func medal(side: CGFloat, isFront: Bool) -> CGFloat {
        side * (isFront ? frontMedalShare : flankMedalShare)
    }

    static func depth(of index: Int) -> CGFloat {
        CGFloat((index + 1) / 2)
    }

    static func direction(of index: Int) -> CGFloat {
        index.isMultiple(of: 2) ? 1 : -1
    }

    public static let spreadShare: CGFloat = 0.316
    static let scaleStep: CGFloat = 0.14
    static let tilt: CGFloat = 5
    static let frontMedalShare: CGFloat = 0.23
    static let flankMedalShare: CGFloat = 0.19
}

public struct CoverFan<Card: View>: View {
    let ids: [String]
    let side: CGFloat
    let spread: CGFloat
    let card: (Int) -> Card

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        ids: [String], side: CGFloat, spread: CGFloat = CoverFanMetric.spreadShare,
        @ViewBuilder card: @escaping (Int) -> Card
    ) {
        self.ids = ids
        self.side = side
        self.spread = spread
        self.card = card
    }

    public var body: some View {
        ZStack(alignment: .top) {
            ForEach(Array(ids.enumerated()), id: \.element) { index, _ in
                let depth = CoverFanMetric.depth(of: index)
                let direction = CoverFanMetric.direction(of: index)
                card(index)
                    .frame(width: side, height: side)
                    .scaleEffect(1 - depth * CoverFanMetric.scaleStep)
                    .rotationEffect(.degrees(Double(depth * direction * CoverFanMetric.tilt)), anchor: .bottom)
                    .offset(x: depth * direction * side * spread)
                    .zIndex(Double(-depth))
            }
        }
        .frame(
            width: CoverFanMetric.width(count: ids.count, side: side, spread: spread),
            height: CoverFanMetric.height(side: side),
            alignment: .top
        )
        .animation(reduceMotion ? nil : Motion.notice, value: ids)
    }
}

public struct FavoritesFan: View {
    public struct Card: Identifiable, Hashable, Sendable {
        public let id: String
        public let coverID: String?
        public let label: String

        public init(id: String, coverID: String?, label: String = "") {
            self.id = id
            self.coverID = coverID
            self.label = label
        }
    }

    let cards: [Card]
    let covers: CoverArtCache
    let side: CGFloat
    let spread: CGFloat
    let isPlaceholder: Bool
    let select: ((Int) -> Void)?

    public init(
        cards: [Card], covers: CoverArtCache, side: CGFloat, spread: CGFloat = CoverFanMetric.spreadShare,
        isPlaceholder: Bool = false, select: ((Int) -> Void)? = nil
    ) {
        self.cards = cards
        self.covers = covers
        self.side = side
        self.spread = spread
        self.isPlaceholder = isPlaceholder
        self.select = select
    }

    public var body: some View {
        CoverFan(ids: cards.map(\.id), side: side, spread: spread) { index in
            let cover = FanCover(
                coverID: cards[index].coverID, covers: covers, index: index, side: side,
                medal: index == 0 && !isPlaceholder ? .symbol("heart.fill", Palette.favorite) : nil
            )
            if let select {
                Button { select(index) } label: { cover }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: cards[index].label))
            } else {
                cover
            }
        }
        .background {
            if !isPlaceholder {
                CoverGlow(coverIDs: cards.prefix(Self.glowCovers).map(\.coverID), covers: covers, side: side * Self.glowScale)
            }
        }
        .accessibilityHidden(select == nil)
    }

    private static let glowCovers = 3
    private static let glowScale: CGFloat = 1.5
}

public struct FanCover: View {
    let coverID: String?
    let covers: CoverArtCache
    let index: Int
    let side: CGFloat
    let medal: CoverMedal.Kind?

    public init(coverID: String?, covers: CoverArtCache, index: Int, side: CGFloat, medal: CoverMedal.Kind?) {
        self.coverID = coverID
        self.covers = covers
        self.index = index
        self.side = side
        self.medal = medal
    }

    public var body: some View {
        CoverView(id: coverID, size: index == 0 ? .large : .grid, covers: covers)
            .frame(width: side, height: side)
            .background(.background)
            .clipShape(shape)
            .overlay { shape.strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline) }
            .elevation(index == 0 ? .artwork : .tile)
            .overlay(alignment: medalAlignment) {
                if let medal {
                    let diameter = CoverFanMetric.medal(side: side, isFront: index == 0)
                    CoverMedal(medal, side: diameter)
                        .padding(.horizontal, Spacing.s)
                        .offset(y: diameter / 2)
                }
            }
            .contentShape(shape)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
    }

    private var medalAlignment: Alignment {
        if index == 0 { return .bottom }
        return index.isMultiple(of: 2) ? .bottomTrailing : .bottomLeading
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
                    .fill(LinearGradient(
                        colors: [.white.opacity(Self.sheen), .clear, .black.opacity(Self.shade)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
            }
            .overlay {
                Circle().strokeBorder(
                    AngularGradient(
                        colors: [.white.opacity(Self.rimLight), metal, .white.opacity(Self.rimFaint), metal, .white.opacity(Self.rimLight)],
                        center: .center, angle: .degrees(Self.rimAngle)
                    ),
                    lineWidth: Self.rimWidth
                )
            }
            .glassEffect(.regular.tint(metal.opacity(Self.tint)), in: .circle)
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
        case .rank(1): Color(red: 0.95, green: 0.7, blue: 0.16)
        case .rank(2): Color(red: 0.6, green: 0.65, blue: 0.73)
        case .rank: Color(red: 0.78, green: 0.47, blue: 0.27)
        case .symbol(_, let color): color
        }
    }

    private static let numeralScale = 0.5
    private static let symbolScale = 0.42
    private static let glyphShade = 0.25
    private static let sheen = 0.45
    private static let shade = 0.14
    private static let rimLight = 0.95
    private static let rimFaint = 0.35
    private static let rimAngle = 225.0
    private static let rimWidth: CGFloat = 1.5
    private static let tint = 0.85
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
