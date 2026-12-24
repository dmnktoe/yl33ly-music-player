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
            Text("Edit Sections")
                .font(.headline)
                .padding(.horizontal, Spacing.l)
                .padding(.top, Spacing.l)
                .padding(.bottom, Spacing.s)
                .accessibilityAddTraits(.isHeader)
            List {
                ForEach($layout.entries) { $entry in
                    Toggle(isOn: $entry.isShown) {
                        Label {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(verbatim: entry.section.title)
                                if needsSetup(entry.section) {
                                    Text("Off in Settings › Integrations")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } icon: {
                            Image(systemName: entry.section.systemImage)
                                .foregroundStyle(.tint)
                        }
                    }
                }
                .onMove { source, destination in
                    layout.entries.move(fromOffsets: source, toOffset: destination)
                }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            Divider()
            HStack(spacing: Spacing.m) {
                Text("Drag to change the order. Hidden sections stay off Home.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Spacing.s)
                Button("Reset to Default") { layout = .standard }
                    .disabled(layout == .standard)
            }
            .padding(Spacing.l)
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

    private static let width: CGFloat = 340
    private static let height: CGFloat = 520
}
#endif
