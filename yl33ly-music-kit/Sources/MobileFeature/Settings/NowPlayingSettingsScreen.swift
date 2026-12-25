#if os(iOS)
import SwiftUI
import yl33lyMusicCore

struct NowPlayingSettingsScreen: View {
    @AppStorage(SettingsKey.mobilePlayerBackground, store: AppProfile.defaults) private var background = PlayerBackground.colors
    @AppStorage(SettingsKey.mobilePlayerProgress) private var showsBarProgress = false
    @AppStorage(SettingsKey.mobileShowsRemaining, store: AppProfile.defaults) private var showsRemaining = true

    var body: some View {
        Form {
            playerSection
        }
        .navigationTitle("Now Playing")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var playerSection: some View {
        Section {
            Picker("Background", selection: $background) {
                Text("Cover Colours").tag(PlayerBackground.colors)
                Text("Blurred Cover").tag(PlayerBackground.artwork)
                Text("Black").tag(PlayerBackground.black)
            }
            Toggle("Progress in Player Bar", isOn: $showsBarProgress)
            Toggle("Show Remaining Time", isOn: $showsRemaining)
        } footer: {
            Text("A tap on the time in Now Playing also switches between remaining time and duration.")
        }
    }
}
#endif
