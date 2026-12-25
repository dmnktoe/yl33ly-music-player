import LibraryStore
import SwiftUI
import Tokens

public struct GenreTile: Sendable, Identifiable, Equatable {
    public let name: String

    public var id: String { name }

    public init(name: String) {
        self.name = name
    }

    @concurrent
    public static func tiles(genres: [String], albums: [AlbumRow]) async -> [GenreTile] {
        var songs: [String: Int] = [:]
        for album in albums {
            for genre in album.genres {
                songs[genre, default: 0] += album.songCount
            }
        }
        return genres
            .sorted { (songs[$0] ?? 0, $1) > (songs[$1] ?? 0, $0) }
            .map { GenreTile(name: $0) }
    }
}

public struct GenreArtworkView: View {
    let genre: String

    public init(genre: String) {
        self.genre = genre
    }

    public static let aspect: CGFloat = 1.3

    public var body: some View {
        GenreArtwork(style: GenreStyle(genre: genre))
            .aspectRatio(Self.aspect, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

public struct GenreTileView: View {
    let genre: GenreTile

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(genre: GenreTile) {
        self.genre = genre
    }

    private static let shape = RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
    private static let plateInset = Spacing.s
    private static let plateShape = RoundedRectangle(cornerRadius: Radius.artwork - plateInset, style: .continuous)
    private static let titleMinimumScale: CGFloat = 0.8
    private static let titleShade = 0.45
    private static let titleShadeRadius: CGFloat = 6
    #if os(macOS)
    private static let titleFont = Font.title2.bold()
    #else
    private static let titleFont = Font.title3.bold()
    #endif

    public var body: some View {
        GenreArtworkView(genre: genre.name)
            .overlay(alignment: .bottom) { plate.padding(Self.plateInset) }
            .clipShape(Self.shape)
            .contentShape(Self.shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(genre.name))
            .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var plate: some View {
        if reduceTransparency {
            title
        } else {
            title.glassEffect(.clear, in: Self.plateShape)
        }
    }

    private var title: some View {
        Text(genre.name)
            .font(Self.titleFont)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(Self.titleShade), radius: Self.titleShadeRadius)
            .lineLimit(2)
            .minimumScaleFactor(Self.titleMinimumScale)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.s)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct GenreArtwork: View {
    let style: GenreStyle

    private struct Glyph {
        let share: CGFloat
        let anchor: UnitPoint
        let tilt: Angle
        let softness: CGFloat
        let strength: Double
    }

    private static let lead = Glyph(share: 1.02, anchor: UnitPoint(x: 0.7, y: 0.46), tilt: .degrees(-10), softness: 0, strength: 1)
    private static let accent = Glyph(share: 0.58, anchor: UnitPoint(x: 0.36, y: 0.3), tilt: .degrees(14), softness: 0.01, strength: 0.8)
    private static let haloShare: CGFloat = 0.14
    private static let haloStrength = 0.6
    private static let sheenShare: CGFloat = 0.035
    private static let sheenStrength = 0.4
    private static let glowShare: CGFloat = 0.75
    private static let glowStrength = 0.3

    var body: some View {
        GeometryReader { proxy in
            let side = proxy.size.height
            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: style.ember, location: 0),
                        .init(color: style.night, location: 0.34),
                        .init(color: style.night, location: 0.68),
                        .init(color: style.dusk, location: 1)
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [style.tint.opacity(Self.glowStrength), .clear],
                    center: Self.lead.anchor, startRadius: 0, endRadius: side * Self.glowShare
                )
                .blendMode(.plusLighter)
                glyph(style.accent, Self.accent, colors: [style.spark, style.highlight, style.tint], in: proxy.size)
                glyph(style.symbol, Self.lead, colors: [style.highlight, style.tint, style.depth], in: proxy.size)
            }
        }
        .drawingGroup()
    }

    private func glyph(_ name: String, _ layout: Glyph, colors: [Color], in size: CGSize) -> some View {
        let side = size.height * layout.share
        let sheen = side * Self.sheenShare
        let symbol = Image(systemName: name)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
        return ZStack {
            symbol
                .foregroundStyle(style.tint)
                .blur(radius: side * Self.haloShare)
                .opacity(Self.haloStrength)
            symbol
                .foregroundStyle(
                    LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                        .shadow(.inner(color: .white.opacity(Self.sheenStrength), radius: sheen, x: sheen, y: sheen))
                )
                .blur(radius: side * layout.softness)
                .opacity(layout.strength)
        }
        .rotationEffect(layout.tilt)
        .position(x: size.width * layout.anchor.x, y: size.height * layout.anchor.y)
    }
}

extension GenreStyle {
    var tint: Color { color(shift: 0, saturation: 0.86, brightness: 0.92) }
    var highlight: Color { color(shift: 0.07, saturation: 0.6, brightness: 1) }
    var spark: Color { color(shift: 0.1, saturation: 0.35, brightness: 1) }
    var depth: Color { color(shift: -0.03, saturation: 0.95, brightness: 0.5) }
    var ember: Color { color(shift: 0, saturation: 0.9, brightness: 0.66) }
    var dusk: Color { color(shift: -0.03, saturation: 0.95, brightness: 0.42) }
    var night: Color { color(shift: 0, saturation: 0.8, brightness: 0.07) }

    private func color(shift: Double, saturation: Double, brightness: Double) -> Color {
        Color(hue: Self.wrapped(hue + shift), saturation: saturation, brightness: brightness)
    }
}
