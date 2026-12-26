#if os(macOS)
import AudioEngine
import DesignSystem
import SwiftUI
import Tokens
import yl33lyMusicCore

struct MainWindowToolbar: View {
    let session: AppModel.Session
    let smartLists: SmartLists
    let pages: LibraryPageStack
    let layout: MainWindowLayout
    let isSearching: Bool
    let sidebarHidden: Bool
    let artwork: CoverTint

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsViewModes = false
    @State private var showsPlaybackModes = false

    var body: some View {
        GeometryReader { proxy in
            let metrics = PlayerToolbarMetrics(width: proxy.size.width)
            HStack(spacing: PlayerToolbarMetrics.groupSpacing) {
                PlaybackNavigation(pages: pages, session: session, metrics: metrics, isSearching: isSearching)
                TransportControls(session: session)
                GeometryReader { display in
                    NowPlayingDisplay(
                        session: session, smartLists: smartLists, pages: pages, displayWidth: display.size.width,
                        isResizing: layout.isLiveResizing, tint: artwork
                    )
                }
                .frame(maxWidth: 540)
                PlaybackOptions(session: session, volumeWidth: metrics.volumeWidth, showsModes: showsPlaybackModes)
                    .fixedSize(horizontal: true, vertical: false)
                HStack(spacing: PlayerToolbarMetrics.groupSpacing) {
                    HStack(spacing: 0) {
                        RoutePickerButton(radio: session.radio)
                        PlayerToolbarDivider()
                        LyricsToolbarButton(playback: session.playback)
                    }
                    .padding(.horizontal, PlayerToolbarMetrics.groupInset)
                    .glassEffect(.regular, in: .capsule)
                    ToolbarViewModeSwitch(selection: pages.root ?? session.playlists.selection ?? .music, expanded: showsViewModes)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .layoutPriority(-1)
            }
            .onChange(of: proxy.size.width, initial: true) { previous, width in
                let viewModes = width >= (showsViewModes ? 1060 : 1120)
                let playbackModes = width >= (showsPlaybackModes ? 900 : 960)
                guard viewModes != showsViewModes || playbackModes != showsPlaybackModes else { return }
                withAnimation(reduceMotion || previous == width ? nil : .smooth(duration: 0.22)) {
                    showsViewModes = viewModes
                    showsPlaybackModes = playbackModes
                }
            }
        }
        .frame(height: NowPlayingDisplay.height)
        .padding(.vertical, Spacing.s)
        .padding(.leading, sidebarHidden ? 144 : Spacing.m)
        .padding(.trailing, Spacing.m)
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }
}

private struct LyricsToolbarButton: View {
    let playback: Playback

    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    private var lyrics: LyricsWindowState { .shared }

    var body: some View {
        let title: LocalizedStringKey = lyrics.isOpen ? "Hide Lyrics" : "Show Lyrics"
        Button(title, systemImage: "quote.bubble") { lyrics.toggle(open: openWindow, dismiss: dismissWindow) }
            .buttonStyle(PlayerToolbarButtonStyle(selected: lyrics.isOpen))
            .help(title)
            .disabled(playback.track == nil && !lyrics.isOpen)
    }
}

private struct TransportControls: View {
    let session: AppModel.Session

    private var playback: Playback { session.playback }
    private var radio: RadioPlayer { session.radio }

    var body: some View {
        HStack(spacing: 0) {
            previousButton
            playButton
            nextButton
        }
        .buttonStyle(PlayerToolbarButtonStyle())
        .padding(.horizontal, PlayerToolbarMetrics.groupInset)
        .glassEffect(.regular, in: .capsule)
    }

    private var isRadio: Bool { radio.station != nil }

    private var previousButton: some View {
        Button {
            if isRadio { radio.playAdjacentStation(by: -1) } else { playback.previousTrackOrRestart() }
        } label: {
            Label(isRadio ? String(localized: "Previous Station") : String(localized: "Previous"), systemImage: "backward.fill")
        }
        .disabled(isRadio ? !radio.canSwitchStations : playback.track == nil)
        .help(
            isRadio ? String(localized: "Previous Station") : String(localized: "Previous")
        )
    }

    private var playButton: some View {
        let isPlaying = isRadio ? radio.isPlaying : playback.isPlaying
        let title = isPlaying ? String(localized: "Pause") : String(localized: "Play")
        return Button {
            session.togglePlayback()
        } label: {
            PlayPauseIcon(isPlaying: isPlaying)
                .accessibilityLabel(title)
        }
        .help(title)
    }

    private var nextButton: some View {
        Button {
            if isRadio { radio.playAdjacentStation(by: 1) } else { playback.next() }
        } label: {
            Label(isRadio ? String(localized: "Next Station") : String(localized: "Next"), systemImage: "forward.fill")
        }
        .disabled(isRadio ? !radio.canSwitchStations : playback.track == nil)
        .help(isRadio ? String(localized: "Next Station") : String(localized: "Next"))
    }
}

private struct PlaybackOptions: View {
    let session: AppModel.Session
    let volumeWidth: CGFloat
    let showsModes: Bool

    @State private var showsQueue = false
    @State private var showsModeMenu = false

    var body: some View {
        HStack(spacing: 0) {
            VolumeSlider(playback: session.playback, width: volumeWidth)
                .padding(.horizontal, PlayerToolbarMetrics.volumeInset)
            PlayerToolbarDivider()
            if showsModes {
                HStack(spacing: 0) {
                    shuffleToggle
                    repeatToggle
                }
                .transition(.blurReplace)
            } else {
                modeMenu
                    .transition(.blurReplace)
            }
            PlayerToolbarDivider()
            queueButton
        }
        .buttonStyle(PlayerToolbarButtonStyle())
        .padding(.horizontal, PlayerToolbarMetrics.groupInset)
        .glassEffect(.regular, in: .capsule)
        .onChange(of: showsModes) { showsModeMenu = false }
    }

    private var modeMenu: some View {
        let playback = session.playback
        let repeats = playback.repeatMode != .off
        return Button {
            showsModeMenu.toggle()
        } label: {
            Label("Shuffle and Repeat", systemImage: repeats ? Self.repeatSymbol(playback.repeatMode) : "shuffle")
                .symbolReplacement()
        }
        .buttonStyle(PlayerToolbarButtonStyle(selected: repeats || playback.isShuffled))
        .disabled(session.radio.station != nil)
        .help("Shuffle and Repeat")
        .popover(isPresented: $showsModeMenu, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                ToolbarMenuRow(title: String(localized: "Shuffle"), systemImage: "shuffle", selected: playback.isShuffled) {
                    playback.setShuffled(!playback.isShuffled)
                }
                Divider()
                ForEach(Playback.Queue.RepeatMode.allCases, id: \.self) { mode in
                    ToolbarMenuRow(
                        title: Self.repeatLabel(mode), systemImage: Self.repeatSymbol(mode), selected: playback.repeatMode == mode
                    ) {
                        playback.setRepeatMode(mode)
                    }
                }
            }
            .fixedSize()
            .padding(Spacing.s)
        }
    }

    private var queueButton: some View {
        Button {
            showsQueue.toggle()
        } label: {
            Label("Up Next", systemImage: "list.bullet")
                .labelStyle(.iconOnly)
        }
        .help("Up Next")
        .popover(isPresented: $showsQueue, arrowEdge: .bottom) {
            QueueList(session: session)
        }
    }

    private var shuffleToggle: some View {
        let playback = session.playback
        return modeButton("Shuffle", systemImage: "shuffle", isOn: playback.isShuffled) {
            playback.setShuffled(!playback.isShuffled)
        }
        .help("Shuffle")
    }

    private var repeatToggle: some View {
        let playback = session.playback
        return modeButton(
            "Repeat", systemImage: Self.repeatSymbol(playback.repeatMode), isOn: playback.repeatMode != .off
        ) {
            playback.cycleRepeatMode()
        }
        .help(Self.repeatLabel(playback.repeatMode))
        .accessibilityValue(Self.repeatLabel(playback.repeatMode))
    }

    private func modeButton(
        _ title: LocalizedStringKey, systemImage: String, isOn: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .symbolReplacement()
                .symbolBounce(when: isOn)
        }
        .buttonStyle(PlayerToolbarButtonStyle(selected: isOn))
        .disabled(session.radio.station != nil)
        .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
    }

    private static func repeatSymbol(_ mode: Playback.Queue.RepeatMode) -> String {
        mode == .one ? "repeat.1" : "repeat"
    }

    private static func repeatLabel(_ mode: Playback.Queue.RepeatMode) -> String {
        switch mode {
        case .off: String(localized: "Repeat: Off")
        case .all: String(localized: "Repeat: All")
        case .one: String(localized: "Repeat: One")
        }
    }
}

struct ToolbarMenuRow: View {
    let title: String
    let systemImage: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: systemImage)
                    .labelStyle(.titleAndIcon)
                Spacer()
                if selected {
                    Image(systemName: "checkmark").fontWeight(.semibold)
                }
            }
            .padding(Spacing.s)
            .contentShape(.rect)
        }
        .buttonStyle(ToolbarSelectionStyle(selected: selected))
        .foregroundStyle(Color.primary.opacity(selected ? 1 : 0.86))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PlayerToolbarDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.30))
            .frame(width: Stroke.hairline, height: 18)
            .frame(width: PlayerToolbarMetrics.separatorWidth)
            .accessibilityHidden(true)
    }
}

struct PlayerToolbarButtonStyle: ButtonStyle {
    var selected: Bool? = nil
    var standalone = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 16, weight: .semibold))
            .frame(width: standalone ? NowPlayingDisplay.height : PlayerToolbarMetrics.buttonWidth, height: NowPlayingDisplay.height)
            .contentShape(.rect)
            .modifier(ToolbarHover(
                selected: selected == true, isPressed: configuration.isPressed,
                inset: selected != nil && !standalone
            ))
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct VolumeSlider: View {
    let playback: Playback
    let width: CGFloat
    var height = NowPlayingDisplay.height

    @State private var isHovered = false
    @State private var isDragging = false

    private static let fillOpacity = 0.85

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: playback.volumeSymbol)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .frame(width: PlayerToolbarMetrics.speakerWidth)
                .accessibilityHidden(true)
            track
        }
    }

    private var track: some View {
        let isActive = isHovered || isDragging
        let knob = ScrubberControl.knobSize
        let thickness = isActive ? ScrubberControl.activeHeight : ScrubberControl.restingHeight
        return GeometryReader { proxy in
            let length = max(1, proxy.size.width - knob)
            let setLevel: (CGPoint) -> Void = { point in
                playback.setVolume(Double(min(1, max(0, (point.x - knob / 2) / length))))
            }
            let level = CGFloat(min(max(playback.volume, 0), 1))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Palette.selectedFill)
                    .frame(width: length, height: thickness)
                Capsule()
                    .fill(Color.primary.opacity(Self.fillOpacity))
                    .frame(width: length * level, height: thickness)
                Circle()
                    .fill(.white)
                    .overlay { Circle().strokeBorder(.black.opacity(0.14), lineWidth: Stroke.hairline) }
                    .shadow(color: .black.opacity(0.35), radius: 1.5, y: 0.5)
                    .frame(width: knob, height: knob)
                    .offset(x: length * level - knob / 2)
            }
            .padding(.horizontal, knob / 2)
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture(coordinateSpace: .local, perform: setLevel)
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        isDragging = true
                        setLevel(value.location)
                    }
                    .onEnded { value in
                        isDragging = false
                        setLevel(value.location)
                    }
            )
        }
        .frame(width: width, height: height)
        .onHover { isHovered = $0 }
        .animation(Motion.quick, value: isActive)
        .help(String(localized: "Volume"))
        .accessibilityRepresentation {
            Slider(value: Binding(get: { playback.volume }, set: { playback.setVolume($0) })) {
                Text("Volume")
            }
        }
    }
}

struct ToolbarSelectionStyle: ButtonStyle {
    let selected: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .modifier(ToolbarHover(selected: selected, isPressed: configuration.isPressed))
            .opacity(isEnabled ? 1 : 0.4)
    }
}

struct ToolbarHover: ViewModifier {
    var selected = false
    var isPressed = false
    var inset = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private var fillOpacity: Double {
        if isEnabled && isPressed { return selected ? 0.34 : 0.14 }
        if isEnabled && isHovered { return selected ? 0.27 : 0.08 }
        return selected ? 0.19 : 0
    }

    func body(content: Content) -> some View {
        content
            .background {
                Capsule()
                    .fill(Color.primary.opacity(fillOpacity))
                    .padding(.horizontal, inset ? 1 : 0)
                    .padding(.vertical, inset ? Spacing.xs : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: fillOpacity)
                    .allowsHitTesting(false)
            }
            .onHover { isHovered = $0 }
    }
}

extension Playback {
    func previousTrackOrRestart() {
        if previousEntry != nil { skipBack() } else { seek(to: 0) }
    }

    var volumeSymbol: String {
        switch volume {
        case ...0: "speaker.slash"
        case ..<0.33: "speaker.wave.1"
        case ..<0.66: "speaker.wave.2"
        default: "speaker.wave.3"
        }
    }
}

#endif
