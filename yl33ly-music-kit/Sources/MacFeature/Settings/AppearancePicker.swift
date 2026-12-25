#if os(macOS)
import AppKit
import SwiftUI
import Tokens
import yl33lyMusicCore

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .system: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    static var stored: AppAppearance {
        AppProfile.defaults.string(forKey: SettingsKey.appearance).flatMap(AppAppearance.init(rawValue:)) ?? .system
    }

    func apply() {
        NSApp.appearance = switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

struct AppearancePicker: View {
    @Binding var selection: AppAppearance
    let usesPureBlack: Bool

    var body: some View {
        HStack(spacing: Spacing.xl) {
            ForEach(AppAppearance.allCases) { appearance in
                let isSelected = selection == appearance
                Button {
                    selection = appearance
                } label: {
                    VStack(spacing: Spacing.xs) {
                        AppearanceThumbnail(appearance: appearance, usesPureBlack: usesPureBlack)
                            .padding(Self.ringGap)
                            .overlay {
                                RoundedRectangle(cornerRadius: AppearanceThumbnail.radius + Self.ringGap, style: .continuous)
                                    .strokeBorder(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: Self.ringWidth)
                            }
                        Text(appearance.title)
                            .font(.callout)
                            .fontWeight(isSelected ? .semibold : .regular)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(appearance.title))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .animation(Motion.quick, value: selection)
        .animation(Motion.quick, value: usesPureBlack)
    }

    private static let ringGap: CGFloat = 3
    private static let ringWidth: CGFloat = 2
}

private struct AppearanceThumbnail: View {
    let appearance: AppAppearance
    let usesPureBlack: Bool

    var body: some View {
        ZStack {
            switch appearance {
            case .light:
                MiniWindow(shade: .light)
            case .dark:
                MiniWindow(shade: dark)
            case .system:
                MiniWindow(shade: .light)
                MiniWindow(shade: dark)
                    .mask(alignment: .trailing) {
                        Rectangle().frame(width: Self.width / 2)
                    }
            }
        }
        .frame(width: Self.width, height: Self.height)
        .clipShape(.rect(cornerRadius: Self.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                .strokeBorder(.separator, lineWidth: Stroke.hairline)
        }
        .accessibilityHidden(true)
    }

    private var dark: MiniWindow.Shade { usesPureBlack ? .black : .dark }

    static let radius: CGFloat = 8
    private static let width: CGFloat = 96
    private static let height: CGFloat = 64
}

private struct MiniWindow: View {
    enum Shade {
        case light, dark, black

        var content: Double {
            switch self {
            case .light: 1
            case .dark: 0.12
            case .black: 0
            }
        }

        var sidebar: Double {
            switch self {
            case .light: 0.92
            case .dark: 0.19
            case .black: 0.09
            }
        }

        var ink: Color {
            self == .light ? .black.opacity(0.18) : .white.opacity(0.3)
        }
    }

    let shade: Shade

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: Self.gap) {
                HStack(spacing: Self.dotGap) {
                    ForEach(0..<Self.dots, id: \.self) { _ in
                        Circle().frame(width: Self.dot, height: Self.dot)
                    }
                }
                .padding(.bottom, Self.gap)
                ForEach(0..<Self.sidebarLines, id: \.self) { _ in
                    Capsule().frame(height: Self.line)
                }
            }
            .foregroundStyle(shade.ink)
            .padding(Self.inset)
            .frame(width: Self.sidebar)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Color(white: shade.sidebar))
            VStack(alignment: .leading, spacing: Self.gap) {
                Capsule()
                    .fill(Palette.accent)
                    .frame(width: Self.headline, height: Self.line)
                ForEach(0..<Self.contentLines, id: \.self) { index in
                    Capsule()
                        .fill(shade.ink)
                        .frame(width: index.isMultiple(of: 2) ? Self.longLine : Self.shortLine, height: Self.line)
                }
            }
            .padding(Self.inset)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(white: shade.content))
        }
    }

    private static let sidebar: CGFloat = 30
    private static let inset: CGFloat = 6
    private static let gap: CGFloat = 4
    private static let line: CGFloat = 3
    private static let dot: CGFloat = 3
    private static let dotGap: CGFloat = 2
    private static let dots = 3
    private static let sidebarLines = 3
    private static let contentLines = 4
    private static let headline: CGFloat = 24
    private static let longLine: CGFloat = 46
    private static let shortLine: CGFloat = 34
}
#endif
