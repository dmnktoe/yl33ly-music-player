import SwiftUI
import Tokens

struct GenrePaint {
    let glare: Color
    let light: Color
    let bright: Color
    let deep: Color
    let dark: Color
    let edge: Color

    init(style: GenreStyle) {
        let depth = style.isWarm ? 1 : 0.94
        let intensity = (0.13..<0.5).contains(style.hue) ? 0.86 : 1
        glare = style.color(shift: style.lift, saturation: 0.42 * depth, brightness: 1)
        light = style.color(shift: style.lift, saturation: 0.72 * depth, brightness: 0.96 * intensity)
        bright = style.color(shift: style.lift * 0.35, saturation: 0.9 * depth, brightness: 0.9 * intensity)
        deep = style.color(shift: 0, saturation: 0.92 * depth, brightness: 0.6 * intensity)
        dark = style.color(shift: 0, saturation: 0.84 * depth, brightness: 0.5 * intensity)
        edge = style.color(shift: style.lift * 0.6, saturation: 0.6 * depth, brightness: intensity)
    }

    static let ground = Color(white: 0.09)
}

struct GenreArtwork: View {
    let style: GenreStyle

    private static let accentPose = GenrePose(
        share: 0.42, anchor: UnitPoint(x: 0.17, y: 0.29), tilt: .degrees(10), focus: UnitPoint(x: 0.8, y: 0.45)
    )

    var body: some View {
        let paint = GenrePaint(style: style)
        GeometryReader { proxy in
            ZStack {
                GenrePaint.ground
                light(paint.dark, at: .topLeading, reach: 0.75, in: proxy.size)
                light(paint.dark.opacity(0.6), at: .topTrailing, reach: 0.55, in: proxy.size)
                symbol(style.accent, pose: Self.accentPose, paint: paint, in: proxy.size)
                symbol(style.symbol, pose: GenreDrawing(rawValue: style.symbol)?.pose ?? GenrePose(), paint: paint, in: proxy.size)
                light(paint.light.opacity(0.7), at: .bottomTrailing, reach: 0.55, in: proxy.size)
                light(paint.light.opacity(0.4), at: .bottomLeading, reach: 0.45, in: proxy.size)
                RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
                    .strokeBorder(paint.bright.opacity(Self.rimStrength), lineWidth: Stroke.hairline * 2)
            }
        }
        .drawingGroup()
    }

    private func symbol(_ name: String, pose: GenrePose, paint: GenrePaint, in size: CGSize) -> some View {
        GenreSymbol(name: name, pose: pose, paint: paint, side: size.height * pose.share)
            .position(x: size.width * pose.anchor.x, y: size.height * pose.anchor.y)
    }

    private func light(_ color: Color, at corner: UnitPoint, reach: CGFloat, in size: CGSize) -> some View {
        RadialGradient(
            stops: [
                .init(color: color, location: 0),
                .init(color: color.opacity(0.55), location: 0.4),
                .init(color: color.opacity(0), location: 1)
            ],
            center: corner, startRadius: 0, endRadius: size.height * reach
        )
    }

    private static let rimStrength = 0.45
}

struct GenreSymbol: View {
    let name: String
    let pose: GenrePose
    let paint: GenrePaint
    let side: CGFloat

    private struct Haze {
        let blur: CGFloat
        let from: CGFloat
        let to: CGFloat
    }

    private static let hazes = [
        Haze(blur: 0.12, from: 0.62, to: 0.86), Haze(blur: 0.05, from: 0.46, to: 0.66), Haze(blur: 0.018, from: 0.32, to: 0.5)
    ]
    private static let canvas: CGFloat = 2.4

    var body: some View {
        ZStack {
            ForEach(Self.hazes.indices, id: \.self) { index in
                let haze = Self.hazes[index]
                glyph
                    .blur(radius: side * haze.blur)
                    .mask { ring(from: haze.from, to: index == 0 ? nil : Self.hazes[index - 1].to) }
            }
            glyph.mask { ring(from: nil, to: Self.hazes[2].to) }
        }
    }

    private var glyph: some View {
        GenreGlyph(name: name, paint: paint, side: side)
            .rotationEffect(pose.tilt)
            .frame(width: side * Self.canvas, height: side * Self.canvas)
    }

    private func ring(from start: CGFloat?, to end: CGFloat?) -> some View {
        let reach: CGFloat = 1.6
        var stops: [Gradient.Stop] = []
        if let start { stops += [.init(color: .clear, location: (start - 0.14) / reach), .init(color: .black, location: start / reach)] }
        if let end { stops += [.init(color: .black, location: (end - 0.06) / reach), .init(color: .clear, location: (end + 0.12) / reach)] }
        let inset = (Self.canvas - 1) / 2
        return RadialGradient(
            stops: stops,
            center: UnitPoint(x: (inset + pose.focus.x) / Self.canvas, y: (inset + pose.focus.y) / Self.canvas),
            startRadius: 0, endRadius: side * reach
        )
    }
}

private struct GenreGlyph: View {
    let name: String
    let paint: GenrePaint
    let side: CGFloat

    var body: some View {
        if let drawing = GenreDrawing(rawValue: name) {
            let layers = drawing.layers
            ZStack {
                ForEach(layers.indices, id: \.self) { index in
                    GenreLayerShape(path: layers[index])
                        .fill(fill(lift: layers.count == 1 ? 0 : CGFloat(index) / CGFloat(layers.count - 1)))
                        .shadow(color: .black.opacity(index == 0 ? 0 : 0.45), radius: side * 0.045, x: side * 0.02, y: side * 0.01)
                }
            }
            .frame(width: side, height: side)
        } else {
            Image(systemName: name)
                .resizable()
                .fontWeight(.black)
                .scaledToFit()
                .foregroundStyle(fill(lift: 0))
                .frame(width: side, height: side)
        }
    }

    private func fill(lift: CGFloat) -> AnyShapeStyle {
        AnyShapeStyle(
            LinearGradient(
                stops: [
                    .init(color: paint.glare, location: 0),
                    .init(color: paint.light, location: 0.14 + lift * 0.05),
                    .init(color: paint.bright, location: 0.42 + lift * 0.1),
                    .init(color: paint.deep, location: 0.82 + lift * 0.16)
                ],
                startPoint: UnitPoint(x: -0.05, y: 0.85), endPoint: UnitPoint(x: 1.05, y: 0.15)
            )
            .shadow(.inner(color: paint.edge.opacity(0.75), radius: side * 0.009, x: side * 0.006, y: side * 0.004))
            .shadow(.inner(color: paint.dark.opacity(0.7), radius: side * 0.05, x: -side * 0.03, y: -side * 0.03))
        )
    }
}

extension GenreStyle {
    public var tint: Color { color(shift: 0, saturation: 0.7, brightness: 0.8) }

    var isWarm: Bool { hue < 0.17 || hue > 0.9 }

    var lift: Double { isWarm ? 0.055 : -0.035 }

    func color(shift: Double, saturation: Double, brightness: Double) -> Color {
        Color(hue: Self.wrapped(hue + shift), saturation: saturation, brightness: brightness)
    }
}
