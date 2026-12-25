#if os(iOS) || os(watchOS)
import NowPlayingShare
import SwiftUI
import Tokens
import UIKit
import WidgetKit

extension Color {
    init(_ tint: WidgetTint) {
        self.init(red: tint.red, green: tint.green, blue: tint.blue)
    }
}

extension WidgetTint {
    func backgroundGradient(adaptsInk: Bool) -> LinearGradient {
        let base = adaptsInk ? surface : legible
        return LinearGradient(
            stops: [
                .init(color: Color(base), location: 0),
                .init(color: Color(base), location: Self.gradientHold),
                .init(color: Color(base.brightened(by: Self.surfaceDrop)), location: 1),
            ],
            startPoint: .top, endPoint: .bottom
        )
    }
}

extension EnvironmentValues {
    @Entry var widgetSurface: Color?
}

extension WidgetTint? {
    var chromatic: WidgetTint? {
        flatMap { $0.hsb.saturation < WidgetTint.neutralSaturation ? nil : $0 }
    }
}

struct WidgetBackground: View {
    let tint: WidgetTint?
    var adaptsInk = true

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let tint = tint.chromatic {
            tint.backgroundGradient(adaptsInk: adaptsInk)
        } else {
            LinearGradient(colors: colorScheme == .dark ? Self.dark : Self.light, startPoint: .top, endPoint: .bottom)
        }
    }

    private static let light = [Color.white, Color(red: 0.949, green: 0.949, blue: 0.957)]
    private static let dark = [Color(red: 0.11, green: 0.11, blue: 0.118), Color.black]
}

struct WidgetInk: ViewModifier {
    let tint: WidgetTint?

    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.primary)
            .environment(\.widgetSurface, surface)
            .environment(\.colorScheme, scheme)
    }

    private var scheme: ColorScheme {
        guard showsBackground else { return .dark }
        guard let tint = tint.chromatic else { return colorScheme }
        return tint.prefersDarkInk ? .light : .dark
    }

    private var surface: Color? {
        guard showsBackground else { return .black }
        return tint.chromatic.map { Color($0.surface) }
    }
}

struct WidgetControlFill: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color {
        environment.colorScheme == .dark ? .white.opacity(Self.onDark) : .black.opacity(Self.onLight)
    }

    private static let onDark = 0.2
    private static let onLight = 0.07
}

struct LogoMark: View {
    let height: CGFloat

    var body: some View {
        LogoGlyph(scale: 1)
            .frame(width: height * LogoGlyph.aspect, height: height)
            .accessibilityHidden(true)
    }
}

struct LogoGlyph: Shape {
    let scale: CGFloat

    func path(in rect: CGRect) -> Path {
        let outline = Self.outline(scale: 1).boundingRect
        let fit = min(rect.width / outline.width, rect.height / outline.height)
        let transform = CGAffineTransform(translationX: rect.midX, y: rect.midY)
            .scaledBy(x: fit, y: fit)
            .translatedBy(x: -outline.midX, y: -outline.midY)
        return Self.outline(scale: scale).applying(transform)
    }

    private static func outline(scale: CGFloat) -> Path {
        let corners = [top, tip, bottom].map { point in
            CGPoint(x: centroid.x + (point.x - centroid.x) * scale, y: centroid.y + (point.y - centroid.y) * scale)
        }
        let radius = cornerRadius * scale
        var path = Path()
        path.move(to: CGPoint(x: corners[0].x, y: centroid.y))
        path.addArc(tangent1End: corners[0], tangent2End: corners[1], radius: radius)
        path.addArc(tangent1End: corners[1], tangent2End: corners[2], radius: radius)
        path.addArc(tangent1End: corners[2], tangent2End: corners[0], radius: radius)
        path.closeSubpath()
        return path
    }

    static let aspect: CGFloat = 668.2 / 721

    private static let top = CGPoint(x: 192.87, y: 32)
    private static let tip = CGPoint(x: 1024.3, y: 512)
    private static let bottom = CGPoint(x: 192.87, y: 992)
    private static let cornerRadius: CGFloat = 163.2
    private static let centroid = CGPoint(x: (top.x + tip.x + bottom.x) / 3, y: 512)
}

struct WidgetCover: View {
    let key: String?
    let cornerRadius: CGFloat

    var body: some View {
        ZStack {
            if let key, let data = NowPlayingShare.readCover(key), let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .widgetAccentedRenderingMode(Self.accentedMode)
                    .aspectRatio(1, contentMode: .fill)
            } else {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(.quaternary)
                        .overlay {
                            Image(systemName: "music.note")
                                .font(.system(size: proxy.size.width * Self.glyphShare, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .shadow(color: .black.opacity(Self.shadowOpacity), radius: Self.shadowRadius, y: Self.shadowOffset)
        .accessibilityHidden(true)
    }

    #if os(watchOS)
    private static var accentedMode: WidgetAccentedRenderingMode { .accentedDesaturated }
    #else
    private static var accentedMode: WidgetAccentedRenderingMode { .fullColor }
    #endif

    private static let glyphShare: CGFloat = 0.4
    private static let shadowOpacity = 0.18
    private static let shadowRadius: CGFloat = 6
    private static let shadowOffset: CGFloat = 3
}

struct LiveTag: View {
    var body: some View {
        HStack(spacing: Spacing.xs) {
            Circle()
                .fill(.red)
                .frame(width: Self.dot, height: Self.dot)
            Text("Live", bundle: .module)
                .font(.caption2.weight(.bold))
                .textCase(.uppercase)
                .kerning(Self.kerning)
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xxs)
        .background(WidgetControlFill(), in: .capsule)
        .widgetAccentable()
    }

    private static let dot: CGFloat = 6
    private static let kerning: CGFloat = 0.4
}

struct WidgetCapsuleLabel: View {
    let title: String
    let systemImage: String

    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.widgetSurface) private var surface
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .labelStyle(.titleAndIcon)
            .lineLimit(1)
            .foregroundStyle(isSolid ? label : Color.primary)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs + Spacing.xxs)
            .background(isSolid ? AnyShapeStyle(Color.primary) : AnyShapeStyle(WidgetControlFill()), in: .capsule)
    }

    private var isSolid: Bool { renderingMode == .fullColor }
    private var label: Color { surface ?? (colorScheme == .dark ? .black : .white) }
}

struct WidgetRoundLabel: View {
    let title: String
    let systemImage: String
    let diameter: CGFloat

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: diameter * Self.glyphShare, weight: .semibold))
            .frame(width: diameter, height: diameter)
            .background(WidgetControlFill(), in: .circle)
            .accessibilityLabel(Text(title))
    }

    private static let glyphShare: CGFloat = 0.4
}

enum WidgetText {
    static let secondary = Color.primary.opacity(0.72)
    static let tertiary = Color.primary.opacity(0.55)
    static let separator = Color.primary.opacity(0.16)

    static var playTitle: String { String(localized: "Play", bundle: .module) }
    static var pauseTitle: String { String(localized: "Pause", bundle: .module) }
    static var nextTitle: String { String(localized: "Next", bundle: .module) }
    static var nextStationTitle: String { String(localized: "Next Station", bundle: .module) }
}

struct WidgetSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(WidgetText.secondary)
            .lineLimit(1)
            .widgetAccentable()
    }
}
#endif
