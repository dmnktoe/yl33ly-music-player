#if os(iOS)
import SwiftUI
import yl33lyMusicCore

struct LibrarySettingsScreen: View {
    @AppStorage(SettingsKey.syncOnActivate) private var syncOnActivate = true
    @AppStorage(SettingsKey.showMissingAlbumTracks, store: AppProfile.defaults) private var showMissingAlbumTracks = false

    var body: some View {
        Form {
            Section {
                Toggle("Check for Changes When Opened", isOn: $syncOnActivate)
            } header: {
                Text("Synchronization")
            } footer: {
                Text("At most every five minutes. yl33ly Music always syncs at launch.")
            }
            Section {
                Toggle("Show Missing Album Tracks", isOn: $showMissingAlbumTracks)
            } header: {
                Text(verbatim: "MusicBrainz")
            } footer: {
                Text("Show tracks you do not own by default when MusicBrainz identifies the album edition.")
            }
        }
        .navigationTitle("Library")
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif
