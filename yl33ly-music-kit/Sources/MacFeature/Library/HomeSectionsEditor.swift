#if os(macOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct HomeSectionsEditor: View {
    @AppStorage(SettingsKey.homeSections, store: AppProfile.defaults) private var layout = HomeLayout.standard
    @AppStorage(SettingsKey.usesListenBrainz, store: AppProfile.defaults) private var usesListenBrainz = false
    @AppStorage(SettingsKey.showsArtistSuggestions, store: AppProfile.defaults) private var showsArtistSuggestions = true
    @AppStorage(SettingsKey.showsNewReleases, store: AppProfile.defaults) private var showsNewReleases = false
    @AppStorage(SettingsKey.usesMusicBrainz, store: AppProfile.defaults) private var usesMusicBrainz = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Edit Sections")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("Drag to change the order. Hidden sections stay off Home.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.l)
            .padding(.bottom, Spacing.s)
            List {
                ForEach($layout.entries) { $entry in
                    HomeSectionRow(entry: $entry, needsSetup: needsSetup(entry.section))
                }
                .onMove { source, destination in
                    layout.entries.move(fromOffsets: source, toOffset: destination)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            Divider()
            HStack {
                Spacer(minLength: 0)
                Button("Reset to Default") { layout = .standard }
                    .disabled(layout == .standard)
                    .fixedSize()
            }
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.m)
        }
        .frame(width: Self.width, height: Self.height)
    }

    private func needsSetup(_ section: HomeSection) -> Bool {
        switch section {
        case .newReleases: !(showsNewReleases && usesMusicBrainz)
        case .artistSuggestions: !(usesListenBrainz && showsArtistSuggestions)
        default: false
        }
    }

    private static let width: CGFloat = 360
    private static let height: CGFloat = 590
}

private struct HomeSectionRow: View {
    @Binding var entry: HomeLayout.Entry
    let needsSetup: Bool

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: "line.3.horizontal")
                .font(.body.weight(.medium))
                .foregroundStyle(isHovered ? .secondary : .tertiary)
                .accessibilityHidden(true)
            Image(systemName: entry.section.systemImage)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .frame(width: Self.iconWidth)
                .opacity(entry.isShown ? 1 : Self.hiddenOpacity)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: entry.section.title)
                    .lineLimit(1)
                if needsSetup {
                    Text("Off in Settings › Integrations")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .opacity(entry.isShown ? 1 : Self.hiddenOpacity)
            .accessibilityHidden(true)
            Spacer(minLength: Spacing.s)
            Toggle(isOn: $entry.isShown) {
                Text(verbatim: entry.section.title)
            }
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.mini)
            .tint(Palette.control)
            .pointerStyle(.link)
        }
        .padding(.horizontal, Spacing.s)
        .frame(maxWidth: .infinity, minHeight: Self.rowHeight, alignment: .leading)
        .background(isHovered ? Palette.hoverFill : .clear, in: .rect(cornerRadius: Radius.thumbnail))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .pointerStyle(.grabIdle)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 1, leading: Spacing.s, bottom: 1, trailing: Spacing.s))
    }

    private static let iconWidth: CGFloat = 20
    private static let rowHeight: CGFloat = 32
    private static let hiddenOpacity = 0.45
}
#endif
