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

public struct GenreTileView: View {
    let genre: GenreTile

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public init(genre: GenreTile) {
        self.genre = genre
    }

    private static let aspect: CGFloat = 1.3
    private static let shape = RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
    private static let titleMinimumScale: CGFloat = 0.8
    private static let titleShade = 0.45
    private static let titleShadeRadius: CGFloat = 6
    #if os(macOS)
    private static let titleFont = Font.title2.bold()
    #else
    private static let titleFont = Font.title3.bold()
    #endif

    public var body: some View {
        GenreArtwork(style: GenreStyle(genre: genre.name))
            .aspectRatio(Self.aspect, contentMode: .fit)
            .clipShape(Self.shape)
            .overlay { surface }
            .contentShape(Self.shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(genre.name))
            .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var surface: some View {
        if reduceTransparency {
            title
        } else {
            title.glassEffect(.clear, in: Self.shape)
        }
    }

    private var title: some View {
        Text(genre.name)
            .font(Self.titleFont)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(Self.titleShade), radius: Self.titleShadeRadius)
            .lineLimit(2)
            .minimumScaleFactor(Self.titleMinimumScale)
            .padding(Spacing.m)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }
}

private struct GenreArtwork: View {
    let style: GenreStyle

    private struct Glyph {
        let share: CGFloat
        let anchor: UnitPoint
        let tilt: Angle
        let softness: CGFloat
    }

    private static let lead = Glyph(share: 1.02, anchor: UnitPoint(x: 0.7, y: 0.46), tilt: .degrees(-10), softness: 0.012)
    private static let accent = Glyph(share: 0.58, anchor: UnitPoint(x: 0.36, y: 0.3), tilt: .degrees(14), softness: 0.03)
    private static let haloShare: CGFloat = 0.14
    private static let haloStrength = 0.85
    private static let sheenShare: CGFloat = 0.035
    private static let sheenStrength = 0.55
    private static let glowShare: CGFloat = 0.75
    private static let glowStrength = 0.5

    var body: some View {
        GeometryReader { proxy in
            let side = proxy.size.height
            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: style.tint, location: 0),
                        .init(color: style.night, location: 0.42),
                        .init(color: style.depth, location: 0.74),
                        .init(color: style.tint, location: 1)
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [style.highlight.opacity(Self.glowStrength), .clear],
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
                .foregroundStyle(colors[0])
                .blur(radius: side * Self.haloShare)
                .opacity(Self.haloStrength)
            symbol
                .foregroundStyle(
                    LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                        .shadow(.inner(color: .white.opacity(Self.sheenStrength), radius: sheen, x: sheen, y: sheen))
                )
                .blur(radius: side * layout.softness)
        }
        .rotationEffect(layout.tilt)
        .position(x: size.width * layout.anchor.x, y: size.height * layout.anchor.y)
    }
}

extension GenreStyle {
    var tint: Color { color(shift: 0, saturation: 0.86, brightness: 0.96) }
    var highlight: Color { color(shift: 0.07, saturation: 0.5, brightness: 1) }
    var spark: Color { color(shift: 0.1, saturation: 0.22, brightness: 1) }
    var depth: Color { color(shift: -0.03, saturation: 0.95, brightness: 0.55) }
    var night: Color { color(shift: 0, saturation: 0.75, brightness: 0.1) }

    private func color(shift: Double, saturation: Double, brightness: Double) -> Color {
        Color(hue: Self.wrapped(hue + shift), saturation: saturation, brightness: brightness)
    }
}
