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
        ZStack {
            LogoGlyph.back
                .opacity(Self.backOpacity)
            LogoGlyph.front
        }
        .frame(width: height * LogoGlyph.aspect, height: height)
        .accessibilityHidden(true)
    }

    private static let backOpacity = 0.55
}

struct LogoGlyph: Shape {
    let start: CGPoint
    let curves: [[CGFloat]]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: start)
        for curve in curves {
            path.addCurve(
                to: CGPoint(x: curve[4], y: curve[5]),
                control1: CGPoint(x: curve[0], y: curve[1]), control2: CGPoint(x: curve[2], y: curve[3])
            )
        }
        path.closeSubpath()
        let fit = min(rect.width / Self.extent.width, rect.height / Self.extent.height)
        return path.applying(
            CGAffineTransform(translationX: rect.midX, y: rect.midY)
                .scaledBy(x: fit, y: fit)
                .translatedBy(x: -Self.extent.midX, y: -Self.extent.midY)
        )
    }

    static let aspect = extent.width / extent.height

    private static let extent = CGRect(x: 174, y: 220, width: 678, height: 590)

    static let front = LogoGlyph(start: CGPoint(x: 672, y: 809), curves: [
        [804, 797, 883, 670, 837, 543],
        [824, 506, 824, 492, 837, 453],
        [895, 279, 685, 140, 558, 267],
        [493, 333, 585, 435, 656, 377],
        [673, 364, 688, 363, 701, 376],
        [717, 392, 705, 414, 680, 414],
        [654, 414, 610, 431, 593, 448],
        [550, 492, 586, 558, 664, 578],
        [697, 586, 708, 608, 691, 631],
        [675, 654, 652, 652, 628, 628],
        [573, 572, 483, 606, 483, 682],
        [483, 751, 580, 817, 672, 809]
    ])

    static let back = LogoGlyph(start: CGPoint(x: 385, y: 807), curves: [
        [415, 803, 441, 792, 466, 775],
        [482, 765, 482, 764, 477, 759],
        [422, 689, 455, 586, 539, 569],
        [539, 569, 545, 568, 545, 568],
        [545, 568, 543, 561, 543, 561],
        [538, 544, 530, 526, 518, 508],
        [497, 474, 493, 456, 498, 419],
        [513, 313, 434, 221, 328, 221],
        [251, 221, 175, 279, 175, 336],
        [175, 407, 265, 437, 308, 381],
        [322, 362, 348, 362, 358, 381],
        [365, 395, 355, 408, 332, 415],
        [237, 443, 220, 535, 304, 565],
        [323, 572, 339, 576, 357, 577],
        [390, 579, 405, 598, 393, 623],
        [382, 648, 357, 653, 333, 635],
        [262, 582, 168, 657, 207, 737],
        [231, 785, 316, 819, 385, 807]
    ])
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
