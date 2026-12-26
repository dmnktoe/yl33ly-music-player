#if os(macOS)
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct SettingsView: View {
    @State private var selection = Category.general

    private enum Category: String, CaseIterable, Identifiable {
        case general, server, appearance, library, playback, notifications, integrations, storage

        var id: Self { self }

        var title: LocalizedStringKey {
            switch self {
            case .general: "General"
            case .appearance: "Appearance"
            case .library: "Library"
            case .playback: "Playback"
            case .notifications: "Notifications"
            case .server: "Server"
            case .integrations: "Integrations"
            case .storage: "Storage"
            }
        }

        var icon: String {
            switch self {
            case .general: "gearshape"
            case .appearance: "paintbrush"
            case .library: "square.stack"
            case .playback: "play.circle"
            case .notifications: "bell"
            case .server: "server.rack"
            case .integrations: "puzzlepiece.extension"
            case .storage: "internaldrive"
            }
        }

        @ViewBuilder var pane: some View {
            switch self {
            case .general: GeneralSettings()
            case .appearance: AppearanceSettings()
            case .library: LibrarySettings()
            case .playback: PlaybackSettings()
            case .notifications: NotificationSettings()
            case .server: ServerSettings()
            case .integrations: IntegrationSettings()
            case .storage: StorageSettings()
            }
        }
    }

    var body: some View {
        TabView(selection: $selection) {
            ForEach(Category.allCases) { category in
                Tab(category.title, systemImage: category.icon, value: category) {
                    category.pane
                }
            }
        }
        .frame(minWidth: 620, idealWidth: 660, minHeight: 420, idealHeight: 490)
    }
}

private struct GeneralSettings: View {
    @AppStorage(SettingsKey.showsMenuBarPlayer, store: AppProfile.defaults) private var showsMenuBarPlayer = true
    @AppStorage(SettingsKey.menuBarPlayerIcon, store: AppProfile.defaults) private var menuBarIcon = MenuBarPlayerIcon.cover
    @AppStorage(SettingsKey.menuBarShowsTitle, store: AppProfile.defaults) private var menuBarShowsTitle = true
    @State private var updater = AppUpdater.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Form {
            Section {
                Toggle("Show in Menu Bar", isOn: $showsMenuBarPlayer)
                Picker("Menu Bar Icon", selection: $menuBarIcon) {
                    ForEach(MenuBarPlayerIcon.allCases, id: \.self) { icon in
                        Text(icon.title).tag(icon)
                    }
                }
                .disabled(!showsMenuBarPlayer)
                Toggle("Show Track Title in Menu Bar", isOn: $menuBarShowsTitle)
                    .disabled(!showsMenuBarPlayer)
            } header: {
                Text("Menu Bar Player")
            } footer: {
                Text("A small player with the current song, the controls and the next songs.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section("Updates") {
                if updater.isAvailable {
                    Toggle("Automatically Check for Updates", isOn: $updater.checksAutomatically)
                    LabeledContent("Version \(AppProfile.version)") {
                        Button("Check Now…") { updater.checkForUpdates() }
                            .disabled(!updater.canCheck)
                    }
                } else {
                    LabeledContent("Version \(AppProfile.version)") {
                        Text("This build does not check for updates.")
                            .foregroundStyle(.secondary)
                    }
                }
                Button("Release Notes") { openWindow(id: ReleaseNotesWindow.id) }
                    .buttonStyle(.accentLink)
            }
        }
        .formStyle(.grouped)
    }
}

private struct AppearanceSettings: View {
    @AppStorage(SettingsKey.showFeaturedOnlyArtists, store: AppProfile.defaults) private var showFeaturedOnlyArtists = true
    @AppStorage(SettingsKey.showPlaylistHeader, store: AppProfile.defaults) private var showsPlaylistHeader = true
    @AppStorage(SettingsKey.appearance, store: AppProfile.defaults) private var appearance = AppAppearance.system
    @AppStorage(SettingsKey.pureBlack, store: AppProfile.defaults) private var pureBlack = false
    @AppStorage(SettingsKey.toolbarCoverColors, store: AppProfile.defaults) private var toolbarCoverColors = false
    @AppStorage(SettingsKey.headerCoverColors, store: AppProfile.defaults) private var headerCoverColors = true
    @AppStorage(SettingsKey.showsPodium, store: AppProfile.defaults) private var showsPodium = false
    @AppStorage(SettingsKey.toolbarShowsTimes, store: AppProfile.defaults) private var toolbarShowsTimes = false

    private enum HeaderStyle {
        case cover, plain, off
    }

    private var headerStyle: Binding<HeaderStyle> {
        Binding {
            guard showsPlaylistHeader else { return .off }
            return headerCoverColors ? .cover : .plain
        } set: { style in
            showsPlaylistHeader = style != .off
            if style != .off { headerCoverColors = style == .cover }
        }
    }

    var body: some View {
        Form {
            Section {
                AppearancePicker(selection: $appearance, usesPureBlack: pureBlack)
                    .padding(.vertical, Spacing.s)
                Toggle("Use Pure Black in Dark Mode", isOn: $pureBlack)
                    .disabled(appearance == .light)
            }
            Section {
                Toggle("Colour the Player in the Toolbar", isOn: $toolbarCoverColors)
            } header: {
                Text("Cover Colours")
            } footer: {
                Text("The toolbar takes its colours from the cover of the current song.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Picker("Style", selection: headerStyle) {
                    Text("Cover").tag(HeaderStyle.cover)
                    Text("Plain").tag(HeaderStyle.plain)
                    Text("Off").tag(HeaderStyle.off)
                }
                Toggle("Podium in Most Played", isOn: $showsPodium)
            } header: {
                Text("Headers")
            } footer: {
                Text("“Cover” shows a large cover behind the title of playlists, albums and genres and colours the Play button to match. “Off” hides the header above playlists and genres; albums keep theirs.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Toggle("Always Show the Track Time in the Toolbar", isOn: $toolbarShowsTimes)
            } footer: {
                Text("Otherwise the elapsed and the remaining time appear while the pointer is over the player.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Toggle("Show Artists with Only Guest Appearances", isOn: $showFeaturedOnlyArtists)
            }
        }
        .formStyle(.grouped)
        .onChange(of: appearance) { appearance.apply() }
    }
}

private struct LibrarySettings: View {
    @AppStorage(SettingsKey.syncOnActivate) private var syncOnActivate = true
    @AppStorage(SettingsKey.showMissingAlbumTracks, store: AppProfile.defaults) private var showMissingAlbumTracks = false
    @AppStorage(SettingsKey.showMadeForYou, store: AppProfile.defaults) private var showsMadeForYou = true

    var body: some View {
        Form {
            Section {
                Toggle("Check for Changes When Switching to yl33ly Music", isOn: $syncOnActivate)
            } header: {
                Text("Synchronization")
            } footer: {
                Text("At most every five minutes. yl33ly Music always syncs at launch.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Toggle("Show Made for You on Home", isOn: $showsMadeForYou)
            } footer: {
                Text("Mixes made by the server, for example by the NaviBeat Mixes and ListenBrainz plugins. When this is off, they appear with your playlists.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Toggle("Show Missing Album Tracks", isOn: $showMissingAlbumTracks)
            } header: {
                Text(verbatim: "MusicBrainz")
            } footer: {
                Text("Show tracks you do not own by default when MusicBrainz identifies the album edition.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
    }
}

private struct NotificationSettings: View {
    @AppStorage(SettingsKey.backgroundNotifications) private var backgroundNotifications = true
    @AppStorage(SettingsKey.songNotifications) private var songNotifications = true

    var body: some View {
        Form {
            Section {
                Toggle("Notify Me About Problems in the Background", isOn: $backgroundNotifications)
                Toggle("Show a Notification When the Song Changes", isOn: $songNotifications)
            } footer: {
                Text("Only while yl33ly Music isn’t the active app. A failed sync or download shows a notification, and so does each new song, with a button for the next one.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
    }
}

private struct PlaybackSettings: View {
    @Environment(AppModel.self) private var app
    @State private var isConfirmingClearHistory = false
    @AppStorage(SettingsKey.crossfade) private var crossfade = false
    @AppStorage(SettingsKey.crossfadeSeconds)
    private var crossfadeSeconds = SettingsKey.defaultCrossfadeSeconds
    @AppStorage(SettingsKey.volumeAdjustment)
    private var volumeAdjustment = VolumeAdjustment.Mode.off.rawValue
    @AppStorage(SettingsKey.remoteControl, store: AppProfile.defaults) private var allowsRemoteControl = true

    var body: some View {
        Form {
            Section {
                Toggle("Crossfade Songs", isOn: $crossfade)
                LabeledContent("Duration") {
                    HStack {
                        Slider(value: $crossfadeSeconds, in: 1...12, step: 1)
                            .accessibilityLabel("Crossfade duration")
                        Text("\(Int(crossfadeSeconds)) s")
                            .monospacedDigit()
                            .frame(width: 34, alignment: .trailing)
                    }
                }
                .disabled(!crossfade)
            } header: {
                Text("Transitions")
            } footer: {
                Text("Consecutive songs from the same album are never crossfaded; they play without a gap.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Picker("Volume Adjustment", selection: $volumeAdjustment) {
                    Text("Off").tag(VolumeAdjustment.Mode.off.rawValue)
                    Text("Per Song").tag(VolumeAdjustment.Mode.track.rawValue)
                    Text("Per Album").tag(VolumeAdjustment.Mode.album.rawValue)
                }
            } header: {
                Text(verbatim: "ReplayGain")
            } footer: {
                Text("Evens out loudness differences using the ReplayGain information in the files. “Per Album” keeps the differences within an album. Songs without this information stay unchanged.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            StreamingQualitySection()
            Section {
                Toggle("Allow Control from iPhone and iPad", isOn: $allowsRemoteControl)
            } header: {
                Text("Remote Control")
            } footer: {
                Text("yl33ly Music on an iPhone or iPad in the same network shows what this Mac is playing and controls it. Only devices signed in with the same account can connect.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                LabeledContent("Player") {
                    Button("Stop Playback") { app.session?.endPlayback() }
                        .disabled(app.session?.hasPlayer != true)
                }
                LabeledContent("Recently Played") {
                    Button("Clear…") { isConfirmingClearHistory = true }
                        .disabled(app.session?.content.hasRecentlyPlayed != true)
                }
            } header: {
                Text("History")
            } footer: {
                Text("Stopping ends playback and empties the queue. Clearing Recently Played empties the list and Continue Listening on this Mac; play counts on the server stay.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Clear Recently Played?", isPresented: $isConfirmingClearHistory) {
            Button("Clear Recently Played", role: .destructive) { app.session?.content.clearRecentlyPlayed() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Play counts and Most Played aren’t affected.")
        }
        .onChange(of: crossfade) { app.session?.playback.playbackSettingsChanged() }
        .onChange(of: crossfadeSeconds) { app.session?.playback.playbackSettingsChanged() }
        .onChange(of: volumeAdjustment) { app.session?.playback.playbackSettingsChanged() }
        .onChange(of: allowsRemoteControl) { RemoteHost.shared.settingsChanged() }
    }
}

private struct ServerSettings: View {
    @Environment(AppModel.self) private var app
    @State private var isConfirmingSignOut = false
    @State private var servers = ServerManagement()

    var body: some View {
        Form {
            if let account = app.session?.account {
                Section("Server") {
                    LabeledContent("Address") {
                        Text(verbatim: account.baseURL.absoluteString)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                    LabeledContent("Username", value: account.username)
                    LabeledContent("Status", value: status)
                }
                Section {
                    LabeledContent("Library") {
                        Button("Reload Entire Library") { app.refresh(mode: .full) }
                        Button("Sync Now") { app.refresh() }
                    }
                } header: {
                    Text("Synchronization")
                } footer: {
                    if let last = app.lastRefresh {
                        Text("Last synced: \(last.formatted(date: .abbreviated, time: .shortened))")
                    }
                }
                .disabled(app.isSynchronizing)
            } else {
                Section {
                    Text("No server is set up.")
                        .foregroundStyle(.secondary)
                }
            }
            ServerListSection(management: servers)
            if app.session != nil {
                Section {
                    Button("Sign Out…", role: .destructive) { isConfirmingSignOut = true }
                        .disabled(app.isSynchronizing)
                }
            }
        }
        .formStyle(.grouped)
        .serverManagement(servers)
        .confirmationDialog("Sign out of the server?", isPresented: $isConfirmingSignOut) {
            Button("Sign Out") {
                Task { await app.signOut(deletingData: false) }
            }
            Button("Sign Out and Delete Local Data", role: .destructive) {
                Task { await app.signOut(deletingData: true) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The password is removed from the keychain. The music on the server is not affected.")
        }
    }

    private var status: String {
        if app.isSynchronizing { return String(localized: "Syncing…") }
        return switch app.connection {
        case .online: String(localized: "Connected")
        case .offline: String(localized: "Unreachable")
        case .unauthorized: String(localized: "Sign-in failed")
        case .unknown: String(localized: "Connecting…")
        }
    }
}

private struct StorageSettings: View {
    @Environment(AppModel.self) private var app
    @AppStorage(SettingsKey.coverCacheLimit)
    private var coverCacheLimit = SettingsKey.defaultCoverCacheLimit

    @AppStorage(SettingsKey.prefetchCovers) private var prefetchCovers = true

    @State private var coverBytes: Int?
    @State private var databaseBytes: Int?

    var body: some View {
        Form {
            Section {
                LabeledContent("Library Database", value: databaseBytes.map(Formats.size) ?? "–")
                LabeledContent("Covers", value: coverBytes.map(Formats.size) ?? "–")
            } header: {
                Text("Disk Usage")
            } footer: {
                Text("Both are copies from the server and are downloaded again when needed.")
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Toggle("Preload Album Covers", isOn: $prefetchCovers)
                Group {
                    if let progress = app.coverPrefetch {
                        ProgressView(value: Double(progress.done), total: Double(max(progress.total, 1))) {
                            Text("\(progress.done.formatted()) of \(progress.total.formatted()) album covers")
                        }
                    } else {
                        Button("Load All Album Covers Now") { app.prefetchCovers(manual: true) }
                            .disabled(app.session == nil)
                    }
                }
            } header: {
                Text("Covers")
            } footer: {
                Text(app.coverPrefetchNote ?? String(localized: "After every sync, yl33ly Music downloads the artwork of all albums instead of waiting until you browse. The album grid and Cover Flow are complete right away, even without a connection."))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Section {
                Picker("Cover Cache Limit", selection: $coverCacheLimit) {
                    Text("250 MB").tag(250)
                    Text("500 MB").tag(500)
                    Text("1 GB").tag(1000)
                    Text("2 GB").tag(2000)
                    Text("Unlimited").tag(0)
                }
                Button("Clear Cover Cache") {
                    Task {
                        await app.session?.covers.removeAll()
                        await measure()
                    }
                }
                .disabled(app.session == nil || coverBytes == 0)
            }
            DownloadStorageSection()
        }
        .formStyle(.grouped)
        .task(id: app.session?.library.location) { await measure() }
        .onChange(of: prefetchCovers) { app.prefetchCovers() }
        .onChange(of: app.coverPrefetch == nil) {
            Task { await measure() }
        }
        .onChange(of: coverCacheLimit) {
            app.pruneCoverCache()
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                await measure()
            }
        }
    }

    private func measure() async {
        guard let session = app.session else {
            coverBytes = nil
            databaseBytes = nil
            return
        }
        coverBytes = await session.covers.diskUsage()
        databaseBytes = session.library.databaseSize()
    }
}
#endif

