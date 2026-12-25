#if os(macOS)
import AppKit
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

@Observable
final class WindowState {
    static let shared = WindowState()

    var miniPlayerIsOpen = false
    var mainIsOpen = false
    @ObservationIgnored var isTerminating = false
    @ObservationIgnored weak var miniWindow: NSWindow?
    @ObservationIgnored var openMainWindow: (() -> Void)?
    @ObservationIgnored var openMiniPlayer: (() -> Void)?
    var requestedPage: LibraryPage?
    var rootRequests = 0

    func closeMiniPlayer() { miniWindow?.close() }
}

struct MiniPlayerView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openWindow) private var openWindow

    @State private var tint = CoverTint(includesAmbience: true)
    @State private var isHovered = false
    @State private var titleBarHeight: CGFloat = 32

    static let width: CGFloat = 440
    static let height: CGFloat = 136
    private static let inset = Spacing.m
    private static let cover = height - 2 * inset

    var body: some View {
        let session = app.session
        let track = session?.radio.station == nil ? session?.playback.track : nil

        HStack(spacing: Spacing.m) {
            cover(session: session, track: track)
            if let session {
                MiniPlayerPanel(session: session, palette: tint.palette)
            } else {
                MiniPlayerHeading(title: "yl33ly Music", titleID: "", isScrolling: false) {
                    Text("Not Signed In")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .padding(Self.inset)
        .frame(width: Self.width, height: Self.height)
        .frame(width: Self.width, height: max(Self.height - titleBarHeight, 1), alignment: .bottom)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { titleBarHeight = $0 }
        .background { PlayerBackdrop(treatment: tint.treatment).ignoresSafeArea() }
        .onHover { isHovered = $0 }
        .background(MiniWindowSetup(showsClose: isHovered))
        .task(id: track?.coverArt) {
            guard let session else { return }
            await tint.update(coverID: track?.coverArt, covers: session.covers)
        }
        .background(WindowVisibility { isOpen, window in
            let state = WindowState.shared
            state.miniWindow = window
            state.miniPlayerIsOpen = isOpen
            if !state.isTerminating {
                AppProfile.defaults.set(isOpen, forKey: SettingsKey.miniPlayerOpen)
            }
        })
    }

    private func cover(session: AppModel.Session?, track: TrackRow?) -> some View {
        Button {
            showInMainWindow(session: session, track: track)
        } label: {
            PlayerArtwork(session: session, radius: Radius.tile)
                .frame(width: Self.cover, height: Self.cover)
        }
        .buttonStyle(.plain)
        .allowsWindowActivationEvents(true)
        .help(track.map { String(localized: "Show \($0.album) in the main window") } ?? String(localized: "Show main window"))
        .accessibilityLabel(
            track.map { String(localized: "Artwork of \($0.album). Show in the main window") } ?? String(localized: "Show main window")
        )
    }

    private func showInMainWindow(session: AppModel.Session?, track: TrackRow?) {
        if let session, let track {
            session.playlists.reveal = BrowserSelection(albumID: track.albumID)
            session.playlists.selection = .music
        }
        openWindow(id: "main")
    }
}

private struct MiniPlayerPanel: View {
    let session: AppModel.Session
    let palette: CoverPalette

    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @AppStorage(SettingsKey.miniPlayerFloats) private var floats = true
    @State private var showsLoading = false
    @State private var showsQueue = false

    private var playback: Playback { session.playback }
    private var radio: RadioPlayer { session.radio }
    private var isRadio: Bool { radio.station != nil }

    private static let volumeWidth: CGFloat = 64

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: Spacing.xs) {
                heading
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !isRadio, let track = playback.track {
                    PlayerFavoriteButton(session: session, track: track)
                }
            }
            Spacer(minLength: Spacing.xs)
            if isRadio {
                PlayerLiveLine(radio: radio, isLoading: showsLoading)
            } else {
                PlayerTimeline(playback: playback, palette: palette, isLoading: showsLoading)
            }
            Spacer(minLength: Spacing.xs)
            controls
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .modifier(PlayerLoading(isLoading: session.isLoadingPlayback, isShown: $showsLoading))
    }

    @ViewBuilder
    private var heading: some View {
        if let station = radio.station {
            MiniPlayerHeading(title: station.name, titleID: station.id, isScrolling: radio.isPlaying) {
                Text(radio.streamTitle ?? radio.statusText)
            }
        } else if let track = playback.track {
            MiniPlayerHeading(title: track.title, titleID: track.id, isScrolling: playback.isPlaying) {
                NowPlayingSubtitle(
                    track: track,
                    openArtist: { show(.artist($0)) },
                    openAlbum: { show(.album($0)) }
                )
            }
        } else {
            MiniPlayerHeading(title: "yl33ly Music", titleID: "", isScrolling: false) {
                Text("Not Playing")
            }
        }
    }

    private var controls: some View {
        HStack(spacing: Spacing.xxs) {
            PlayerTransport(session: session, metric: .compact)
            Spacer(minLength: Spacing.s)
            volume
            PlayerSymbolButton(title: String(localized: "Up Next"), systemImage: "list.bullet", isOn: showsQueue) {
                showsQueue.toggle()
            }
            .disabled(isRadio)
            .popover(isPresented: $showsQueue, arrowEdge: .bottom) {
                QueueList(session: session)
            }
            options
            PlayerSymbolButton(title: String(localized: "Switch to Main Window"), systemImage: "macwindow") {
                openWindow(id: "main")
                WindowState.shared.closeMiniPlayer()
            }
        }
    }

    private var volume: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: playback.volumeSymbol)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .frame(width: PlayerToolbarMetrics.speakerWidth)
                .accessibilityHidden(true)
            Slider(value: Binding(get: { playback.volume }, set: { playback.setVolume($0) })) {
                Text("Volume")
            }
            .labelsHidden()
            .controlSize(.mini)
            .frame(width: Self.volumeWidth)
        }
        .padding(.trailing, Spacing.xs)
    }

    private var options: some View {
        let lyrics = LyricsWindowState.shared
        return Menu {
            Toggle("Shuffle", systemImage: "shuffle", isOn: Binding(
                get: { playback.isShuffled },
                set: { playback.setShuffled($0) }
            ))
            .disabled(isRadio)
            Picker("Repeat", systemImage: "repeat", selection: Binding(
                get: { playback.repeatMode },
                set: { playback.setRepeatMode($0) }
            )) {
                Text("Off").tag(Playback.Queue.RepeatMode.off)
                Text("All").tag(Playback.Queue.RepeatMode.all)
                Text("One").tag(Playback.Queue.RepeatMode.one)
            }
            .disabled(isRadio)

            Divider()

            Button(lyrics.isOpen ? String(localized: "Hide Lyrics") : String(localized: "Show Lyrics"), systemImage: "quote.bubble") {
                lyrics.toggle(open: openWindow, dismiss: dismissWindow)
            }
            Toggle("Keep on Top", systemImage: "pin", isOn: $floats)

            if isRadio {
                Divider()
                Button("Stop", systemImage: "stop.fill") { radio.stop() }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: Self.optionsGlyph, weight: .semibold))
                .frame(width: Self.optionsSide, height: Self.optionsSide)
                .contentShape(.circle)
                .modifier(ToolbarHover())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(String(localized: "More"))
        .accessibilityLabel(String(localized: "More"))
    }

    private static let optionsSide: CGFloat = 26
    private static let optionsGlyph: CGFloat = 12

    private func show(_ page: LibraryPage) {
        WindowState.shared.requestedPage = page
        openWindow(id: "main")
    }
}

private struct MiniPlayerHeading<Subtitle: View>: View {
    let title: String
    let titleID: String
    let isScrolling: Bool
    let subtitle: Subtitle

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(title: String, titleID: String, isScrolling: Bool, @ViewBuilder subtitle: () -> Subtitle) {
        self.title = title
        self.titleID = titleID
        self.isScrolling = isScrolling
        self.subtitle = subtitle()
    }

    private static var titleFont: Font { .system(size: 14, weight: .semibold) }
    private static var subtitleFont: Font { .system(size: 12) }
    private static var titleHeight: CGFloat { 18 }
    private static var shift: CGFloat { 4 }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            ZStack {
                ToolbarMarquee(text: title, font: Self.titleFont, isEnabled: isScrolling, alignment: .leading)
                    .id(titleID)
                    .transition(.asymmetric(
                        insertion: .offset(y: Self.shift).combined(with: .opacity),
                        removal: .offset(y: -Self.shift).combined(with: .opacity)
                    ))
            }
            .frame(height: Self.titleHeight)
            .clipped()
            .animation(reduceMotion ? nil : Motion.standard, value: titleID)
            subtitle
                .font(Self.subtitleFont)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

private struct MiniWindowSetup: NSViewRepresentable {
    let showsClose: Bool

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ probe: Probe, context: Context) {
        probe.showsClose = showsClose
        probe.apply()
    }

    final class Probe: NSView {
        var showsClose = false
        private var didRestore = false

        private static let autosaveName = "MiniPlayer" + (AppProfile.name.map { "." + $0 } ?? "")

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
            DispatchQueue.main.async { [weak self] in self?.restorePosition() }
        }

        func apply() {
            guard let window else { return }
            window.collectionBehavior.insert(.fullScreenAuxiliary)
            window.standardWindowButton(.miniaturizeButton)?.isHidden = true
            window.standardWindowButton(.zoomButton)?.isHidden = true
            window.standardWindowButton(.closeButton)?.animator().alphaValue = showsClose ? 1 : 0
        }

        private func restorePosition() {
            guard !didRestore, let window else { return }
            didRestore = true
            window.setFrameUsingName(Self.autosaveName)
            window.setFrameAutosaveName(Self.autosaveName)
        }
    }
}

struct WindowVisibility: NSViewRepresentable {
    let onChange: (Bool, NSWindow) -> Void

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ probe: Probe, context: Context) { probe.onChange = onChange }

    static func dismantleNSView(_ probe: Probe, coordinator: ()) { probe.stop() }

    final class Probe: NSView {
        var onChange: ((Bool, NSWindow) -> Void)?
        private var observers: [NSObjectProtocol] = []
        private var visibility: NSKeyValueObservation?
        private var lastReported: Bool?
        private weak var lastWindow: NSWindow?
        private var closingUntil = Date.distantPast
        private static let closeAnimation: TimeInterval = 0.6

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard let window else { return report(false) }
            lastWindow = window
            let center = NotificationCenter.default
            observers.append(center.addObserver(
                forName: NSWindow.willCloseNotification, object: window, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.windowWillClose() }
            })
            for name in [NSWindow.didChangeOcclusionStateNotification, NSWindow.didBecomeKeyNotification] {
                observers.append(center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.windowChanged() }
                })
            }
            visibility = window.observe(\.isVisible) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.windowChanged() }
            }
            DispatchQueue.main.async { [weak self] in self?.windowChanged() }
        }

        func stop() {
            observers.forEach(NotificationCenter.default.removeObserver)
            observers = []
            visibility = nil
        }

        private func windowWillClose() {
            closingUntil = Date().addingTimeInterval(Self.closeAnimation)
            report(false)
            readLater()
        }

        private func windowChanged() {
            readState()
            readLater()
        }

        private func readLater() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.closeAnimation + 0.1) { [weak self] in
                self?.readState()
            }
        }

        private func readState() {
            guard let window, Date() >= closingUntil else { return }
            report(window.isVisible || window.isMiniaturized)
        }

        private func report(_ isOpen: Bool) {
            guard let lastWindow, isOpen != lastReported else { return }
            lastReported = isOpen
            onChange?(isOpen, lastWindow)
        }
    }
}

struct MiniPlayerCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some Commands {
        CommandGroup(before: .windowList) {
            let state = WindowState.shared
            let _ = (state.openMainWindow = { openWindow(id: "main") })
            let _ = (state.openMiniPlayer = { openWindow(id: "mini") })
            Button("yl33ly Music") { openWindow(id: "main") }
                .keyboardShortcut("0")

            Button(state.miniPlayerIsOpen ? String(localized: "Hide MiniPlayer") : String(localized: "Show MiniPlayer")) {
                if state.miniPlayerIsOpen {
                    state.closeMiniPlayer()
                } else {
                    openWindow(id: "mini")
                }
            }
            .keyboardShortcut("m", modifiers: [.command, .control])

            if state.mainIsOpen || !state.miniPlayerIsOpen {
                Button("Switch to MiniPlayer") {
                    openWindow(id: "mini")
                    dismissWindow(id: "main")
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])
            } else {
                Button("Switch to Main Window") {
                    openWindow(id: "main")
                    state.closeMiniPlayer()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])
            }
        }
    }
}
#endif

