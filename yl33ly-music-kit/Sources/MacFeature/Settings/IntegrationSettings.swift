#if os(macOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct IntegrationSettings: View {
    @Environment(AppModel.self) private var app
    @AppStorage(SettingsKey.usesMusicBrainz, store: AppProfile.defaults) private var usesMusicBrainz = true
    @AppStorage(SettingsKey.usesListenBrainz, store: AppProfile.defaults) private var usesListenBrainz = false
    @AppStorage(SettingsKey.showsArtistSuggestions, store: AppProfile.defaults) private var showsArtistSuggestions = true
    @AppStorage(SettingsKey.showsNewReleases, store: AppProfile.defaults) private var showsNewReleases = false

    var body: some View {
        Form {
            Section {
                ForEach(ServerCapability.allCases) { capability in
                    LabeledContent {
                        Text(state(of: capability))
                    } label: {
                        Label(capability.title, systemImage: capability.systemImage)
                    }
                }
            } header: {
                Text("Your Server")
            } footer: {
                Text("Detected at every sync. The server decides which features it offers.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                ForEach(OutsideService.allCases) { service in
                    OutsideServiceToggle(service: service)
                }
            } header: {
                Text("Outside Services")
            } footer: {
                Text("Everything else in yl33ly Music works without these services. Turning one off stops its requests right away.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Toggle("Show New Releases on Home", isOn: $showsNewReleases)
                if showsNewReleases, usesMusicBrainz, let releases = app.session?.newReleases {
                    LabeledContent("Last Checked") {
                        if releases.isChecking {
                            ProgressView()
                                .controlSize(.small)
                        } else if releases.hasFailed {
                            Text("MusicBrainz couldn’t be reached.")
                        } else if let date = releases.lastCheck {
                            Text(date, format: .relative(presentation: .named))
                        } else {
                            Text("Not Yet")
                        }
                    }
                }
            } header: {
                Text("New Releases")
            } footer: {
                Text("New and announced releases by up to 40 of your favorite and most played artists. Once a day, the MusicBrainz IDs of these artists are sent to musicbrainz.org.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .disabled(!usesMusicBrainz)
            Section {
                Toggle("Suggest Artists on Home", isOn: $showsArtistSuggestions)
            } header: {
                Text("Artists You Might Like")
            } footer: {
                Text("Needs ListenBrainz. Artist pages show similar artists even without the suggestions on Home.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .disabled(!usesListenBrainz)
        }
        .formStyle(.grouped)
        .onChange(of: showsArtistSuggestions) { app.session?.artistSuggestions.settingsChanged() }
        .onChange(of: usesListenBrainz) { app.session?.artistSuggestions.settingsChanged() }
        .onChange(of: showsNewReleases) { app.session?.newReleases.settingsChanged() }
        .onChange(of: usesMusicBrainz) { app.session?.newReleases.settingsChanged() }
    }

    private func state(of capability: ServerCapability) -> String {
        guard let capabilities = app.capabilities else { return String(localized: "Unknown") }
        return capabilities.contains(capability) ? String(localized: "Available") : String(localized: "Not Available")
    }
}

private struct OutsideServiceToggle: View {
    let service: OutsideService

    @AppStorage private var isOn: Bool

    init(service: OutsideService) {
        self.service = service
        _isOn = AppStorage(wrappedValue: service.isOnByDefault, service.key, store: AppProfile.defaults)
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Label {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: service.title)
                    Text(verbatim: service.privacyNote)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: service.systemImage)
            }
        }
        .onChange(of: isOn) { _, isOn in
            if !isOn { service.cancelRequests() }
        }
    }
}
#endif
