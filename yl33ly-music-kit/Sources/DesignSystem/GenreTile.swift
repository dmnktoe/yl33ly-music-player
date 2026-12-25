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

    @Environment(\.colorScheme) private var colorScheme

    public init(genre: String) {
        self.genre = genre
    }

    public static let aspect: CGFloat = 1.3

    public var body: some View {
        let style = GenreStyle(genre: genre)
        GenreArtwork(style: style, paint: GenrePaint(style: style, scheme: colorScheme))
            .aspectRatio(Self.aspect, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

public struct GenreTileView: View {
    let genre: GenreTile

    @Environment(\.colorScheme) private var colorScheme

    public init(genre: GenreTile) {
        self.genre = genre
    }

    private static let shape = RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
    private static let titleMinimumScale: CGFloat = 0.8
    private static let titleShadeRadius: CGFloat = 8
    #if os(macOS)
    private static let titleFont = Font.title2.weight(.semibold)
    #else
    private static let titleFont = Font.title3.weight(.semibold)
    #endif

    public var body: some View {
        GenreArtworkView(genre: genre.name)
            .overlay(alignment: .bottomLeading) { title }
            .clipShape(Self.shape)
            .contentShape(Self.shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(genre.name))
            .accessibilityAddTraits(.isButton)
    }

    private var title: some View {
        let paint = GenrePaint(style: GenreStyle(genre: genre.name), scheme: colorScheme)
        return Text(genre.name)
            .font(Self.titleFont)
            .foregroundStyle(paint.title)
            .shadow(color: paint.titleShade, radius: Self.titleShadeRadius)
            .lineLimit(2)
            .minimumScaleFactor(Self.titleMinimumScale)
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.m)
    }
}

struct GenrePaint {
    let ground: Color
    let haze: Color
    let glow: Color
    let front: [Gradient.Stop]
    let frontBloom: [Color]
    let back: [Gradient.Stop]
    let backBloom: [Color]
    let shadow: Color
    let sheen: Color
    let floor: Color
    let rim: [Color]
    let title: Color
    let titleShade: Color

    init(style: GenreStyle, scheme: ColorScheme) {
        if scheme == .dark {
            ground = style.color(shift: 0, saturation: 0.75, brightness: 0.045)
            haze = style.color(shift: 0.02, saturation: 0.75, brightness: 0.3)
            glow = style.color(shift: 0.04, saturation: 0.62, brightness: 0.4)
            front = [
                .init(color: style.color(shift: 0.06, saturation: 0.3, brightness: 0.8), location: 0),
                .init(color: style.color(shift: 0.03, saturation: 0.56, brightness: 0.7), location: 0.14),
                .init(color: style.color(shift: 0, saturation: 0.7, brightness: 0.55), location: 0.48),
                .init(color: style.color(shift: -0.03, saturation: 0.78, brightness: 0.34), location: 1)
            ]
            frontBloom = [
                style.color(shift: 0.07, saturation: 0.55, brightness: 0.65),
                style.color(shift: 0.05, saturation: 0.7, brightness: 0.55)
            ]
            back = [
                .init(color: style.color(shift: 0.1, saturation: 0.3, brightness: 0.55), location: 0),
                .init(color: style.color(shift: 0.09, saturation: 0.5, brightness: 0.48), location: 0.22),
                .init(color: style.color(shift: 0.07, saturation: 0.7, brightness: 0.4), location: 1)
            ]
            backBloom = [
                style.color(shift: 0.1, saturation: 0.45, brightness: 0.45),
                style.color(shift: 0.08, saturation: 0.65, brightness: 0.38)
            ]
            shadow = ground.opacity(0.85)
            sheen = .white.opacity(0.16)
            floor = ground.opacity(0.4)
            rim = [
                style.color(shift: 0.05, saturation: 0.4, brightness: 1).opacity(0.35),
                style.color(shift: 0, saturation: 0.88, brightness: 0.9).opacity(0.15),
                style.color(shift: 0.04, saturation: 0.72, brightness: 0.9).opacity(0.3)
            ]
            title = .white
            titleShade = .black.opacity(0.45)
        } else {
            ground = style.color(shift: 0, saturation: 0.07, brightness: 0.985)
            haze = style.color(shift: 0.02, saturation: 0.24, brightness: 1)
            glow = style.color(shift: 0.04, saturation: 0.2, brightness: 1)
            front = [
                .init(color: style.color(shift: 0.06, saturation: 0.22, brightness: 1), location: 0),
                .init(color: style.color(shift: 0.03, saturation: 0.36, brightness: 1), location: 0.14),
                .init(color: style.color(shift: 0, saturation: 0.48, brightness: 0.95), location: 0.48),
                .init(color: style.color(shift: -0.03, saturation: 0.55, brightness: 0.84), location: 1)
            ]
            frontBloom = [
                style.color(shift: 0.07, saturation: 0.42, brightness: 1),
                style.color(shift: 0.05, saturation: 0.38, brightness: 1)
            ]
            back = [
                .init(color: style.color(shift: 0.1, saturation: 0.16, brightness: 1), location: 0),
                .init(color: style.color(shift: 0.09, saturation: 0.24, brightness: 1), location: 0.22),
                .init(color: style.color(shift: 0.07, saturation: 0.36, brightness: 0.98), location: 1)
            ]
            backBloom = [
                style.color(shift: 0.1, saturation: 0.32, brightness: 1),
                style.color(shift: 0.08, saturation: 0.3, brightness: 1)
            ]
            shadow = style.color(shift: -0.03, saturation: 0.7, brightness: 0.45).opacity(0.18)
            sheen = .white.opacity(0.7)
            floor = ground.opacity(0.5)
            rim = [
                Color.white.opacity(0.95),
                style.color(shift: 0, saturation: 0.6, brightness: 0.9).opacity(0.3),
                style.color(shift: 0.04, saturation: 0.6, brightness: 0.92).opacity(0.6)
            ]
            title = style.color(shift: -0.02, saturation: 0.85, brightness: 0.26)
            titleShade = .white.opacity(0.7)
        }
    }
}

private enum Grain {
    static let side = 128
    static let strength = 0.14

    static let image: CGImage? = {
        var state: UInt64 = 0x9e3779b97f4a7c15
        var bytes = [UInt8](repeating: 0, count: side * side)
        for index in bytes.indices {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            bytes[index] = UInt8(truncatingIfNeeded: state >> 56)
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(
            width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )
    }()
}

private struct GenreArtwork: View {
    let style: GenreStyle
    let paint: GenrePaint

    @Environment(\.displayScale) private var displayScale

    private struct Glyph {
        let share: CGFloat
        let anchor: UnitPoint
        let tilt: Angle
        let focus: UnitPoint
        let fade: UnitPoint
        let reach: CGFloat
        let bloom: CGFloat
        let shadow: CGFloat
    }

    private static let lead = Glyph(
        share: 0.84, anchor: UnitPoint(x: 0.7, y: 0.44), tilt: .degrees(-12), focus: .topTrailing, fade: .bottomLeading,
        reach: 0.5, bloom: 0.07, shadow: 0.075
    )
    private static let accent = Glyph(
        share: 0.5, anchor: UnitPoint(x: 0.34, y: 0.32), tilt: .degrees(12), focus: .bottomTrailing, fade: .topLeading,
        reach: 0.34, bloom: 0.09, shadow: 0
    )
    private static let focusFalloff: CGFloat = 0.36
    private static let bloomStart: CGFloat = 0.5
    private static let bloomStrength = 0.9
    private static let sheenShare: CGFloat = 0.018
    private static let floorStart = 0.55

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: paint.haze, location: 0),
                        .init(color: paint.ground, location: 0.34),
                        .init(color: paint.ground, location: 0.62),
                        .init(color: paint.glow, location: 1)
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                glyph(style.accent, Self.accent, stops: paint.back, bloom: paint.backBloom, in: proxy.size)
                glyph(style.symbol, Self.lead, stops: paint.front, bloom: paint.frontBloom, in: proxy.size)
                LinearGradient(
                    stops: [.init(color: paint.floor.opacity(0), location: Self.floorStart), .init(color: paint.floor, location: 1)],
                    startPoint: .topTrailing, endPoint: .bottomLeading
                )
                if let grain = Grain.image {
                    Image(decorative: grain, scale: displayScale)
                        .resizable(resizingMode: .tile)
                        .blendMode(.overlay)
                        .opacity(Grain.strength)
                }
                RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: paint.rim, startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: Stroke.hairline * 2
                    )
            }
        }
        .drawingGroup()
    }

    private func glyph(_ name: String, _ layout: Glyph, stops: [Gradient.Stop], bloom: [Color], in size: CGSize) -> some View {
        let side = size.height * layout.share
        let sheen = side * Self.sheenShare
        let symbol = Image(systemName: name)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
        let fill = LinearGradient(stops: stops, startPoint: layout.focus, endPoint: layout.fade)
        return ZStack {
            if layout.shadow > 0 {
                symbol
                    .foregroundStyle(paint.shadow)
                    .blur(radius: side * layout.shadow)
            }
            symbol
                .foregroundStyle(LinearGradient(colors: bloom, startPoint: layout.focus, endPoint: layout.fade))
                .blur(radius: side * layout.bloom)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .clear, location: layout.reach * Self.bloomStart),
                            .init(color: .black, location: layout.reach + Self.focusFalloff)
                        ],
                        startPoint: layout.focus, endPoint: layout.fade
                    )
                    .padding(-side * layout.bloom * 3)
                }
                .opacity(Self.bloomStrength)
            symbol
                .foregroundStyle(fill.shadow(.inner(color: paint.sheen, radius: sheen, x: sheen, y: sheen)))
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: layout.reach),
                            .init(color: .clear, location: layout.reach + Self.focusFalloff)
                        ],
                        startPoint: layout.focus, endPoint: layout.fade
                    )
                }
        }
        .rotationEffect(layout.tilt)
        .position(x: size.width * layout.anchor.x, y: size.height * layout.anchor.y)
    }
}

extension GenreStyle {
    func color(shift: Double, saturation: Double, brightness: Double) -> Color {
        Color(hue: Self.wrapped(hue + shift), saturation: saturation, brightness: brightness)
    }
}
