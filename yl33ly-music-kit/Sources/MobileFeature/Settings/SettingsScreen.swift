#if os(iOS)
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct SettingsScreen: View {
    let session: AppModel.Session

    @Environment(AppModel.self) private var app
    @Environment(\.horizontalSizeClass) private var sizeClass

    @AppStorage(SettingsKey.crossfade) private var crossfade = false
    @AppStorage(SettingsKey.remoteControl, store: AppProfile.defaults) private var allowsRemoteControl = true
    @AppStorage(SettingsKey.crossfadeSeconds)
    private var crossfadeSeconds = SettingsKey.defaultCrossfadeSeconds
    @AppStorage(SettingsKey.volumeAdjustment)
    private var volumeAdjustment = VolumeAdjustment.Mode.off.rawValue
    @AppStorage(SettingsKey.mobileAppearance) private var appearance = Appearance.system
    @AppStorage(SettingsKey.mobileHomeSections) private var homeLayout = HomeLayout.standard
    @AppStorage(SettingsKey.mobileTabs) private var tabChoice = TabChoice.standard
    @State private var showsTabEditor = false
    @State private var editedTabs: TabChoice?
    @State private var password = ""
    @State private var passwordError: String?
    @State private var isSigningIn = false
    @State private var isConfirmingSignOut = false
    @State private var isConfirmingClearHistory = false
    @State private var query = ""
    @State private var remote = RemoteControl.shared
    @State private var showsRemoteDevices = false
    @State private var servers = ServerManagement()
    @State private var serverName = ""
    @State private var appIcon = AppIcon.current

    private var playback: Playback { session.playback }

    var body: some View {
        List {
            if query.isEmpty {
                accountSection
                statusSection
                if app.connection == .unauthorized { passwordSection }
                Section {
                    pageRow(.appearance, value: appearance.title)
                    if SettingsPage.available.contains(.appIcon) {
                        pageRow(.appIcon, value: appIcon.title)
                    }
                    pageRow(.lists)
                    pageRow(.nowPlaying)
                }
                Section {
                    pageRow(.home, value: homeValue)
                    pageRow(.tabs, value: tabsValue)
                }
                Section {
                    pageRow(.library, value: syncValue)
                    pageRow(.playback)
                    pageRow(.equalizer, value: equalizerValue)
                }
                Section {
                    pageRow(.integrations)
                    pageRow(.storage, value: downloadsValue)
                }
                aboutSection
            } else {
                searchResults
            }
        }
        .listStyle(.insetGrouped)
        .tint(Palette.control)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .automatic), prompt: Text("Search Settings"))
        .navigationTitle("More")
        .navigationBarTitleDisplayMode(.large)
        .onChange(of: crossfade) { playback.playbackSettingsChanged() }
        .onChange(of: crossfadeSeconds) { playback.playbackSettingsChanged() }
        .onChange(of: volumeAdjustment) { playback.playbackSettingsChanged() }
        .sheet(isPresented: $showsTabEditor, onDismiss: applyTabEdits) {
            NavigationStack {
                TabsScreen(choice: tabChoice, limit: tabLimit) { editedTabs = $0 }
            }
            .tint(Palette.control)
        }
    }

    // MARK: - Overview

    private var accountSection: some View {
        Section("Server") {
            NavigationLink {
                destination(.server)
            } label: {
                AccountCard(
                    title: app.accountList.title(for: session.account),
                    address: serverDetail,
                    status: status,
                    color: statusColor
                )
            }
            let others = app.accountList.accounts.filter { $0 != session.account }
            if !others.isEmpty {
                NavigationLink {
                    destination(.server)
                } label: {
                    HStack(spacing: Spacing.l) {
                        OtherServers(titles: others.map { app.accountList.title(for: $0) })
                            .frame(width: AccountCard.avatar, alignment: .leading)
                        Text("Other Servers")
                        Spacer(minLength: Spacing.s)
                        Text(others.count, format: .number)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var statusSection: some View {
        if app.isSynchronizing {
            Section {
                HStack(spacing: Spacing.m) {
                    Text(app.syncProgress?.label ?? String(localized: "Syncing…"))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Spacer(minLength: Spacing.s)
                    ProgressView()
                }
                .animation(Motion.quick, value: app.syncProgress?.label)
            }
        } else if case .offline = app.connection {
            Section {
                NavigationLink {
                    destination(.server)
                } label: {
                    HStack {
                        Text("Server Unreachable")
                        Spacer(minLength: Spacing.s)
                        StatusBadge(systemImage: "wifi.slash", color: Palette.warning)
                    }
                }
            }
        }
    }

    private var aboutSection: some View {
        Section {
            pageRow(.about, value: AppProfile.version)
            NavigationLink {
                ReleaseNotesScreen()
            } label: {
                SettingsRowLabel(title: String(localized: "Release Notes"), systemImage: "sparkles", color: .indigo)
            }
            ExternalLinkRow(
                title: String(localized: "Report a Problem"), systemImage: "ladybug.fill", color: .red,
                destination: AppProfile.issuesURL
            )
        } footer: {
            AppSignature()
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        let matches = SettingsPage.available.filter { $0.matches(query) }
        if matches.isEmpty {
            ContentUnavailableView.search(text: query)
                .listRowBackground(Color.clear)
        } else {
            Section {
                ForEach(matches) { page in
                    pageRow(page)
                }
            }
        }
    }

    @ViewBuilder
    private func pageRow(_ page: SettingsPage, value: String? = nil) -> some View {
        if page == .tabs {
            Button {
                showsTabEditor = true
            } label: {
                pageLabel(page, value: value)
                    .foregroundStyle(Color.primary)
            }
        } else {
            NavigationLink {
                destination(page)
            } label: {
                pageLabel(page, value: value)
            }
        }
    }

    private func pageLabel(_ page: SettingsPage, value: String?) -> some View {
        LabeledContent {
            if let value {
                Text(verbatim: value)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(1)
            }
        } label: {
            SettingsRowLabel(title: page.title, systemImage: page.systemImage, color: page.color)
        }
    }

    private func destination(_ target: SettingsPage) -> some View {
        content(of: target)
            .tint(Palette.control)
    }

    @ViewBuilder
    private func content(of target: SettingsPage) -> some View {
        switch target {
        case .server:
            Form {
                serverSection
                synchronizationSection
                ServerListSection(management: servers)
                signOutSection
            }
            .navigationTitle("Server")
            .navigationBarTitleDisplayMode(.inline)
            .serverManagement(servers)
            .confirmationDialog("Sign Out of the Server?", isPresented: $isConfirmingSignOut, titleVisibility: .visible) {
                Button("Sign Out") {
                    Task { await app.signOut(deletingData: false) }
                }
                Button("Sign Out and Delete Local Data", role: .destructive) {
                    Task { await app.signOut(deletingData: true) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The password is removed from the keychain. The music on the server isn’t affected.")
            }
        case .appearance:
            AppearanceScreen()
        case .appIcon:
            AppIconScreen(selection: $appIcon)
        case .lists:
            ListsScreen(session: session)
        case .nowPlaying:
            NowPlayingSettingsScreen()
        case .home:
            HomeSectionsScreen()
        case .tabs:
            EmptyView()
        case .playback:
            page("Playback") {
                transitionsSection
                volumeSection
                StreamingQualitySection()
                remoteSection
                historySection
            }
        case .equalizer:
            EqualizerScreen(playback: playback)
        case .library:
            LibrarySettingsScreen()
        case .integrations:
            IntegrationsScreen()
        case .storage:
            StorageScreen(session: session)
        case .about:
            AboutScreen(session: session)
        }
    }

    private var homeValue: String {
        String(localized: "\(homeLayout.shown.count) of \(HomeSection.allCases.count)")
    }

    private var tabsValue: String {
        let pages = tabChoice.pages.prefix(tabLimit)
        return pages.isEmpty ? "–" : pages.map(\.title).formatted(.list(type: .and))
    }

    private var tabLimit: Int {
        UIDevice.current.userInterfaceIdiom == .pad && sizeClass == .regular ? TabChoice.limit : TabChoice.compactLimit
    }

    private func applyTabEdits() {
        guard let editedTabs else { return }
        self.editedTabs = nil
        tabChoice = editedTabs
    }

    private var equalizerValue: String {
        let equalizer = playback.equalizer
        guard equalizer.isEnabled else { return String(localized: "Off") }
        return equalizer.preset?.name ?? String(localized: "Custom")
    }

    private var downloadsValue: String? {
        let bytes = session.downloads.totalBytes
        return bytes > 0 ? Formats.size(bytes: bytes) : nil
    }

    private var syncValue: String? {
        app.lastRefresh?.formatted(.relative(presentation: .named))
    }

    private func page(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        Form { content() }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Server

    private var serverSection: some View {
        Section("Server") {
            LabeledContent("Name") {
                TextField("Name", text: $serverName, prompt: Text(verbatim: session.account.displayName))
                    .multilineTextAlignment(.trailing)
                    .submitLabel(.done)
            }
            .onChange(of: session.account, initial: true) {
                serverName = app.accountList.names[session.account] ?? ""
            }
            .onChange(of: serverName) { app.rename(session.account, to: serverName) }
            LabeledContent("Address", value: session.account.baseURL.absoluteString)
            LabeledContent("Username", value: session.account.username)
            LabeledContent("Status", value: status)
        }
    }

    private var passwordSection: some View {
        Section {
            SecureField("New Password", text: $password)
                .textContentType(.password)
                .submitLabel(.go)
                .onSubmit(signInAgain)
            Button("Sign In Again", action: signInAgain)
                .disabled(password.isEmpty || isSigningIn)
        } header: {
            Text("Sign-In")
        } footer: {
            Text(passwordError ?? String(localized: "The server rejected the saved password."))
                .foregroundStyle(passwordError == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(Palette.error))
        }
    }

    private var synchronizationSection: some View {
        Section {
            Button("Sync Now") { app.refresh() }
                .disabled(app.isSynchronizing)
            Button("Reload Entire Library") { app.refresh(mode: .full) }
                .disabled(app.isSynchronizing)
        } header: {
            Text("Synchronization")
        } footer: {
            if let last = app.lastRefresh {
                Text("Last synced: \(last.formatted(date: .abbreviated, time: .shortened))")
            }
        }
    }

    private var signOutSection: some View {
        Section {
            Button("Sign Out…", role: .destructive) { isConfirmingSignOut = true }
                .frame(maxWidth: .infinity)
        }
    }

    private var serverDetail: String {
        let url = session.account.baseURL
        let host = url.host().map { host in url.port.map { "\(host):\($0)" } ?? host } ?? url.absoluteString
        return "\(session.account.username) · \(host)"
    }

    private var statusColor: Color {
        app.isSynchronizing ? Palette.control : app.connection.statusColor
    }

    private var status: String {
        if app.isSynchronizing { return String(localized: "Syncing…") }
        return switch app.connection {
        case .online: String(localized: "Connected")
        case .offline: String(localized: "Unreachable")
        case .unauthorized: String(localized: "Sign-In Failed")
        case .unknown: String(localized: "Connecting…")
        }
    }

    private func signInAgain() {
        guard !password.isEmpty, !isSigningIn else { return }
        isSigningIn = true
        passwordError = nil
        Task {
            do {
                try await app.updatePassword(password)
                password = ""
            } catch {
                passwordError = error.localizedDescription
            }
            isSigningIn = false
        }
    }

    // MARK: - Playback

    private var transitionsSection: some View {
        Section {
            Toggle("Crossfade Songs", isOn: $crossfade)
            if crossfade {
                LabeledContent("Duration") {
                    HStack {
                        Slider(value: $crossfadeSeconds, in: 1...12, step: 1)
                            .accessibilityLabel("Crossfade Duration")
                        Text("\(Int(crossfadeSeconds)) s")
                            .monospacedDigit()
                            .frame(width: 40, alignment: .trailing)
                    }
                }
            }
        } header: {
            Text("Transitions")
        } footer: {
            Text("Consecutive songs from the same album are never crossfaded; they play without a gap.")
        }
    }

    private var volumeSection: some View {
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
        }
    }

    private var remoteSection: some View {
        Section {
            Toggle("Show Macs in the Same Network", isOn: $allowsRemoteControl)
                .onChange(of: allowsRemoteControl) { remote.settingsChanged() }
            if allowsRemoteControl, !remote.devices.isEmpty {
                Button("Devices") { showsRemoteDevices = true }
                    .sheet(isPresented: $showsRemoteDevices) {
                        RemoteDevicesSheet(session: session)
                    }
            }
        } header: {
            Text("Remote Control")
        } footer: {
            Text("When a Mac signed in with the same account plays music, the player shows it and controls it. Playback can move between the Mac and this device.")
        }
    }

    private var historySection: some View {
        Section {
            Button("Close Player") { session.endPlayback() }
                .disabled(!session.hasPlayer)
            Button("Clear Recently Played…", role: .destructive) { isConfirmingClearHistory = true }
                .disabled(!session.content.hasRecentlyPlayed)
        } header: {
            Text("History")
        } footer: {
            Text("Closing the player ends playback and empties the queue. Clearing Recently Played empties the list, Continue Listening and the widgets on this device; play counts on the server stay.")
        }
        .confirmationDialog("Clear Recently Played?", isPresented: $isConfirmingClearHistory, titleVisibility: .visible) {
            Button("Clear Recently Played", role: .destructive) { session.content.clearRecentlyPlayed() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Play counts and Most Played aren’t affected.")
        }
    }
}

private enum SettingsPage: CaseIterable, Identifiable {
    case server, appearance, appIcon, lists, nowPlaying, home, tabs, library, playback, equalizer, integrations, storage, about

    var id: Self { self }

    static var available: [SettingsPage] {
        UIApplication.shared.supportsAlternateIcons ? allCases : allCases.filter { $0 != .appIcon }
    }

    var title: String {
        switch self {
        case .server: String(localized: "Server")
        case .appearance: String(localized: "Appearance")
        case .appIcon: String(localized: "App Icon")
        case .lists: String(localized: "Lists and Grids")
        case .nowPlaying: String(localized: "Now Playing")
        case .home: String(localized: "Home")
        case .tabs: String(localized: "Tabs")
        case .library: String(localized: "Library")
        case .playback: String(localized: "Playback")
        case .equalizer: String(localized: "Equalizer")
        case .integrations: String(localized: "Integrations")
        case .storage: String(localized: "Storage")
        case .about: String(localized: "About yl33ly Music")
        }
    }

    var systemImage: String {
        switch self {
        case .server: "server.rack"
        case .appearance: "paintbrush.fill"
        case .appIcon: "app.fill"
        case .lists: "square.grid.2x2.fill"
        case .nowPlaying: "music.note"
        case .home: LibrarySection.homeSymbol
        case .tabs: "dock.rectangle"
        case .library: "square.stack.fill"
        case .playback: "play.fill"
        case .equalizer: "slider.vertical.3"
        case .integrations: "puzzlepiece.extension.fill"
        case .storage: "internaldrive.fill"
        case .about: "info"
        }
    }

    var color: Color {
        switch self {
        case .server: .indigo
        case .appearance: .blue
        case .appIcon: .cyan
        case .lists: .indigo
        case .nowPlaying: .pink
        case .home: .orange
        case .tabs: .gray
        case .library: .green
        case .playback: .red
        case .equalizer: .orange
        case .integrations: .purple
        case .storage: .gray
        case .about: .gray
        }
    }

    func matches(_ query: String) -> Bool {
        ([title] + keywords).contains { $0.localizedStandardContains(query.trimmingCharacters(in: .whitespaces)) }
    }

    private var keywords: [String] {
        switch self {
        case .server: [
            String(localized: "Address"), String(localized: "Username"), String(localized: "Password"), String(localized: "Name"),
            String(localized: "Sync Now"), String(localized: "Reload Entire Library"), String(localized: "Sign Out…"),
        ]
        case .appearance: [String(localized: "Display"), String(localized: "Dark"), String(localized: "Light")]
        case .lists: [
            String(localized: "Song Lists"), String(localized: "Grids"), String(localized: "Columns"), String(localized: "Row Height"),
            String(localized: "Covers"), String(localized: "Albums"), String(localized: "Playlists"), String(localized: "Artists"),
        ]
        case .nowPlaying: [String(localized: "Player"), String(localized: "Background"), String(localized: "Show Remaining Time")]
        case .home: [String(localized: "Edit Sections"), String(localized: "Navigation")]
        case .tabs: [String(localized: "Navigation")]
        case .playback: [
            String(localized: "Crossfade Songs"), String(localized: "Volume Adjustment"), String(localized: "Streaming Quality"),
            String(localized: "History"), String(localized: "Remote Control"), String(localized: "Transitions"),
        ]
        case .appIcon: AppIcon.allCases.map(\.title)
        case .equalizer: [String(localized: "Preamp")]
        case .library: [
            String(localized: "Sync"), String(localized: "Check for Changes When Opened"), String(localized: "Show Missing Album Tracks"),
        ]
        case .integrations: OutsideService.allCases.map(\.title) + ServerCapability.allCases.map(\.title)
        case .storage: [String(localized: "Covers"), String(localized: "Downloads"), String(localized: "Cellular")]
        case .about: [
            String(localized: "Version"), String(localized: "Release Notes"), String(localized: "Report a Problem"),
            String(localized: "Acknowledgements"), String(localized: "Source Code"),
        ]
        }
    }
}

struct SettingsRowLabel: View {
    let title: String
    let systemImage: String
    let color: Color

    var body: some View {
        Label {
            Text(verbatim: title)
        } icon: {
            SettingsIcon(systemImage: systemImage, color: color)
        }
    }
}

struct SettingsIcon: View {
    let systemImage: String
    let color: Color

    var body: some View {
        Image(systemName: systemImage)
            .symbolVariant(.fill)
            .symbolRenderingMode(.hierarchical)
            .font(.system(size: Self.glyph, weight: .medium))
            .imageScale(.medium)
            .foregroundStyle(.white)
            .frame(width: Self.side, height: Self.side)
            .background(color, in: .rect(cornerRadius: Self.radius, style: .continuous))
            .accessibilityHidden(true)
    }

    private static let side: CGFloat = 29
    private static let glyph: CGFloat = 16
    private static let radius: CGFloat = 7
}

private struct AccountCard: View {
    let title: String
    let address: String
    let status: String
    let color: Color

    var body: some View {
        HStack(spacing: Spacing.l) {
            Monogram(title: title, font: .title.weight(.semibold))
                .frame(width: Self.avatar, height: Self.avatar)
                .overlay(alignment: .bottomTrailing) {
                    Circle()
                        .fill(color)
                        .frame(width: Self.dot, height: Self.dot)
                        .overlay(Circle().strokeBorder(Color(.secondarySystemGroupedBackground), lineWidth: Self.ring))
                }
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: title)
                    .font(.title2.weight(.semibold))
                    .lineLimit(1)
                Text(verbatim: address)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(.vertical, Spacing.s)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(status))
    }

    static let avatar: CGFloat = 68
    private static let dot: CGFloat = 18
    private static let ring: CGFloat = 3
}

private struct OtherServers: View {
    let titles: [String]

    var body: some View {
        HStack(spacing: -Self.overlap) {
            ForEach(Array(titles.prefix(Self.limit).enumerated()), id: \.offset) { _, title in
                Monogram(title: title, font: .subheadline.weight(.semibold))
                    .frame(width: Self.side, height: Self.side)
                    .overlay(Circle().strokeBorder(Color(.secondarySystemGroupedBackground), lineWidth: Self.ring))
            }
        }
        .accessibilityHidden(true)
    }

    private static let side: CGFloat = 36
    private static let overlap: CGFloat = 10
    private static let ring: CGFloat = 2
    private static let limit = 3
}

private struct Monogram: View {
    let title: String
    let font: Font

    var body: some View {
        Text(verbatim: title.first.map { String($0).uppercased() } ?? "N")
            .font(font)
            .foregroundStyle(Palette.onAccent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.accent.gradient, in: .circle)
    }
}

private struct StatusBadge: View {
    let systemImage: String
    let color: Color

    var body: some View {
        Image(systemName: systemImage)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: Self.side, height: Self.side)
            .background(color, in: .circle)
            .accessibilityHidden(true)
    }

    private static let side: CGFloat = 26
}
#endif

