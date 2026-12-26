#if os(iOS)
import DesignSystem
import SwiftUI
import Tokens
import yl33lyMusicCore

struct AppearanceScreen: View {
    @AppStorage(SettingsKey.mobileAppearance) private var appearance = Appearance.system
    @AppStorage(SettingsKey.mobileStillArtwork) private var holdsArtworkStill = false

    @AppStorage(SettingsKey.headerCoverColors, store: AppProfile.defaults) private var showsHeaderCovers = true
    @AppStorage(SettingsKey.showsPodium, store: AppProfile.defaults) private var showsPodium = false
    @AppStorage(SettingsKey.showsFavoriteFilters, store: AppProfile.defaults) private var showsFavoriteFilters = true

    var body: some View {
        Form {
            appearanceSection
            headerSection
        }
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSection: some View {
        Section {
            Picker("Style", selection: $showsHeaderCovers) {
                Text("Cover").tag(true)
                Text("Plain").tag(false)
            }
            Toggle("Podium in Most Played", isOn: $showsPodium)
            Toggle("Moods and Genres in Favorites", isOn: $showsFavoriteFilters)
        } header: {
            Text("Headers")
        } footer: {
            Text("“Cover” shows a large cover behind the title of playlists and genres.")
        }
    }

    private var appearanceSection: some View {
        Section {
            AppearancePicker(selection: $appearance)
                .listRowInsets(EdgeInsets(top: Spacing.l, leading: Spacing.l, bottom: Spacing.l, trailing: Spacing.l))
            Toggle("Hold Cover Animations Still", isOn: $holdsArtworkStill)
        } footer: {
            Text("Stops the drifting colours behind Now Playing.")
        }
    }
}

private struct AppearancePicker: View {
    @Binding var selection: Appearance

    var body: some View {
        HStack(spacing: Spacing.l) {
            ForEach(Appearance.allCases) { appearance in
                Button {
                    selection = appearance
                } label: {
                    VStack(spacing: Spacing.s) {
                        AppearanceThumbnail(appearance: appearance)
                        Text(verbatim: appearance.title)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Image(systemName: selection == appearance ? "checkmark.circle.fill" : "circle")
                            .symbolReplacement()
                            .font(.title3)
                            .foregroundStyle(selection == appearance ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: appearance.title))
                .accessibilityAddTraits(selection == appearance ? .isSelected : [])
            }
        }
        .animation(Motion.quick, value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

private struct AppearanceThumbnail: View {
    let appearance: Appearance

    var body: some View {
        RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
            .fill(fill)
            .overlay(alignment: .top) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    ForEach(0..<Self.lines, id: \.self) { index in
                        Capsule()
                            .fill(lineColor(at: index))
                            .frame(width: index == 0 ? Self.width * 0.45 : Self.width * 0.62, height: Self.lineHeight)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.s)
                .padding(.top, Spacing.s)
            }
            .overlay {
                RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                    .strokeBorder(.separator, lineWidth: Stroke.hairline)
            }
            .frame(width: Self.width, height: Self.height)
            .accessibilityHidden(true)
    }

    private var fill: AnyShapeStyle {
        switch appearance {
        case .light: AnyShapeStyle(Color.white)
        case .dark: AnyShapeStyle(Color.black)
        case .system:
            AnyShapeStyle(LinearGradient(stops: [.init(color: .white, location: 0.5), .init(color: .black, location: 0.5)], startPoint: .leading, endPoint: .trailing))
        }
    }

    private func lineColor(at index: Int) -> Color {
        if index == 0 { return Palette.control }
        switch appearance {
        case .light: return .black.opacity(0.18)
        case .dark: return .white.opacity(0.3)
        case .system: return .gray.opacity(0.45)
        }
    }

    private static let width: CGFloat = 64
    private static let height: CGFloat = 110
    private static let radius: CGFloat = 12
    private static let lines = 4
    private static let lineHeight: CGFloat = 5
}
#endif
