import SwiftUI
import Tokens

public struct GenreHero: View {
    let genre: String
    let details: String
    let isStill: Bool
    let showsStage: Bool

    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 56

    public init(genre: String, details: String, isStill: Bool, showsStage: Bool = true) {
        self.genre = genre
        self.details = details
        self.isStill = isStill
        self.showsStage = showsStage
    }

    public static let height: CGFloat = 320
    public static let plainHeight: CGFloat = 100

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(verbatim: genre)
                .font(.system(size: titleSize, weight: .heavy))
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .minimumScaleFactor(Self.titleMinimumScale)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: details)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.l)
        .frame(height: showsStage ? Self.height : Self.plainHeight, alignment: .bottom)
        .background {
            if showsStage { GenreStage(style: GenreStyle(genre: genre), isStill: isStill) }
        }
    }

    private static let titleTracking: CGFloat = -1.6
    private static let titleMinimumScale: CGFloat = 0.5
}

private struct GenreStage: View {
    let style: GenreStyle
    let isStill: Bool

    private struct Prop {
        var trailing: CGFloat?
        var leading: CGFloat = 0
        var y: CGFloat
        var side: CGFloat
        var tilt = Angle.zero
        var blur: CGFloat = 0
        var parallax: CGFloat
        var drift: CGFloat
        var sway: Angle
        var duration: Double

        func x(in width: CGFloat) -> CGFloat {
            trailing.map { width - $0 } ?? leading
        }
    }

    private static let far = Prop(
        leading: 66, y: 0.2, side: 120, blur: 7, parallax: 0.34, drift: 10, sway: .degrees(9), duration: 7
    )
    private static let near = Prop(
        trailing: 28, y: 0.8, side: 58, tilt: .degrees(-24), blur: 2, parallax: -0.12, drift: -12, sway: .degrees(-12), duration: 5
    )

    private var main: Prop {
        Prop(trailing: 134, y: 0.41, side: GenreHero.height * pose.share, parallax: 0.18, drift: 6, sway: .degrees(3), duration: 6)
    }

    private var pose: GenrePose { GenreDrawing(rawValue: style.symbol)?.pose ?? GenrePose() }

    var body: some View {
        let paint = GenrePaint(style: style)
        GeometryReader { proxy in
            ZStack {
                glow(paint, in: proxy.size)
                prop(Self.far, name: style.accent, pose: accentPose, paint: paint, in: proxy.size)
                prop(main, name: style.symbol, pose: pose, paint: paint, in: proxy.size)
                prop(Self.near, name: style.accent, pose: accentPose, paint: paint, in: proxy.size)
            }
        }
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .black, location: 0),
                    .init(color: .black, location: Self.fadeStart),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            .padding(.top, -Self.topReach)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var accentPose: GenrePose { GenrePose(tilt: .degrees(10), focus: UnitPoint(x: 0.5, y: 0.5)) }

    private func glow(_ paint: GenrePaint, in size: CGSize) -> some View {
        RadialGradient(
            colors: [paint.light.opacity(Self.glowStrength), paint.light.opacity(0)],
            center: .center, startRadius: 0, endRadius: GenreHero.height * Self.glowReach
        )
        .frame(width: GenreHero.height * Self.glowReach * 2, height: GenreHero.height * Self.glowReach * 2)
        .position(x: main.x(in: size.width), y: size.height * main.y)
    }

    private func prop(_ prop: Prop, name: String, pose: GenrePose, paint: GenrePaint, in size: CGSize) -> some View {
        let parallax = prop.parallax
        return GenreSymbol(name: name, pose: pose, paint: paint, side: prop.side)
            .drawingGroup()
            .blur(radius: prop.blur)
            .rotationEffect(prop.tilt)
            .modifier(Floating(drift: prop.drift, sway: prop.sway, duration: prop.duration, isStill: isStill))
            .position(x: prop.x(in: size.width), y: size.height * prop.y)
            .visualEffect { content, proxy in
                content.offset(y: -proxy.frame(in: .scrollView(axis: .vertical)).minY * parallax)
            }
    }

    private static let fadeStart = 0.66
    private static let topReach: CGFloat = 200
    private static let glowStrength = 0.35
    private static let glowReach: CGFloat = 0.8
}

private struct Floating: ViewModifier {
    let drift: CGFloat
    let sway: Angle
    let duration: Double
    let isStill: Bool

    func body(content: Content) -> some View {
        if isStill {
            content
        } else {
            content.phaseAnimator([false, true]) { view, isRaised in
                view
                    .rotationEffect(isRaised ? sway : -sway)
                    .offset(y: isRaised ? -drift : drift)
            } animation: { _ in
                .easeInOut(duration: duration)
            }
        }
    }
}
