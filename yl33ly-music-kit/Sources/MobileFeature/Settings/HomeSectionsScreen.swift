#if os(iOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct HomeSectionsScreen: View {
    @AppStorage(SettingsKey.mobileHomeSections) private var layout = HomeLayout.standard
    @AppStorage(SettingsKey.usesListenBrainz, store: AppProfile.defaults) private var usesListenBrainz = false
    @AppStorage(SettingsKey.showsArtistSuggestions, store: AppProfile.defaults) private var showsArtistSuggestions = true
    @AppStorage(SettingsKey.showsNewReleases, store: AppProfile.defaults) private var showsNewReleases = false
    @AppStorage(SettingsKey.usesMusicBrainz, store: AppProfile.defaults) private var usesMusicBrainz = true

    var body: some View {
        List {
            Section {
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
                                .symbolRenderingMode(.hierarchical)
                        }
                    }
                }
                .onMove { source, destination in
                    layout.entries.move(fromOffsets: source, toOffset: destination)
                }
            } footer: {
                Text("Drag the handles to change the order. Hidden sections stay off Home.")
            }
            Section {
                Button("Reset to Default") { layout = .standard }
                    .disabled(layout == .standard)
            }
        }
        .environment(\.editMode, .constant(.active))
        .tint(Palette.control)
        .navigationTitle("Edit Sections")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func needsSetup(_ section: HomeSection) -> Bool {
        switch section {
        case .newReleases: !(showsNewReleases && usesMusicBrainz)
        case .artistSuggestions: !(usesListenBrainz && showsArtistSuggestions)
        default: false
        }
    }
}
#endif
