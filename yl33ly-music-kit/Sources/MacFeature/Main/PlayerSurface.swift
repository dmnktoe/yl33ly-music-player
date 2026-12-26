#if os(macOS)
import AppKit
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct PlayerBackdrop: View {
    let treatment: CoverTreatment?
    var showsMaterial = true
    var fadesDownward = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if showsMaterial {
                Rectangle().fill(.regularMaterial)
            }
            if let treatment, treatment.palette.isColorful, !reduceTransparency, contrast == .standard {
                wash(treatment)
                    .id(treatment.id)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : NowPlayingDisplay.coverFade, value: treatment?.id)
        .accessibilityHidden(true)
    }

    private func wash(_ treatment: CoverTreatment) -> some View {
        let dark = scheme == .dark
        let colors = treatment.palette.colors
        let veil = dark ? Color.black : Color.white
        return ZStack {
            LinearGradient(
                colors: [colors[0].opacity(dark ? 0.26 : 0.18), colors[1].opacity(dark ? 0.1 : 0.07), .clear],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            LinearGradient(
                colors: [veil.opacity(dark ? 0.18 : 0.2), veil.opacity(dark ? 0.4 : 0.46)],
                startPoint: .top, endPoint: .bottom
            )
        }
        .background {
            if let ambient = treatment.ambient {
                Color.clear.overlay {
                    Image(decorative: ambient, scale: 1)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFill()
                }
                .padding(-Self.bleed)
                .blur(radius: Self.softness)
                .saturation(dark ? 1.3 : 1.15)
                .opacity(dark ? 0.42 : 0.3)
            }
        }
        .clipped()
        .mask {
            if fadesDownward {
                LinearGradient(
                    stops: [
                        .init(color: .white, location: 0),
                        .init(color: .white, location: Self.fadeStart),
                        .init(color: .white.opacity(Self.fadeFloor), location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            } else {
                Rectangle()
            }
        }
    }

    private static let bleed: CGFloat = 48
    private static let softness: CGFloat = 28
    private static let fadeStart = 0.42
    private static let fadeFloor = 0.3
}

struct PlayerArtwork: View {
    let session: AppModel.Session?
    let radius: CGFloat
    var shadow = Elevation.tile

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let station = session?.radio.station
        let track = session?.playback.track
        let isPaused = station == nil && track != nil && session?.playback.isPlaying == false
        ZStack {
            if let session, let station {
                StationArtworkImage(name: station.name, image: session.radio.stationImage)
            } else if let session {
                NowPlayingCover(id: track?.coverArt, covers: session.covers)
            } else {
                Rectangle().fill(.quaternary)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                    }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .saturation(isPaused ? Self.pausedSaturation : 1)
        .clipShape(.rect(cornerRadius: radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.42), .white.opacity(0.06), .black.opacity(0.22)],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: Stroke.hairline
                )
        }
        .elevation(shadow)
        .animation(reduceMotion ? nil : .smooth(duration: 0.6), value: isPaused)
        .accessibilityHidden(true)
    }

    private static let pausedSaturation = 0.55
}

struct PlayerSymbolButton: View {
    let title: String
    let systemImage: String
    var side: CGFloat = 26
    var glyph: CGFloat = 12
    var isOn: Bool?
    var tint: Color?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: glyph, weight: .semibold))
                .symbolReplacement()
                .foregroundStyle(tint ?? .primary)
                .frame(width: side, height: side)
                .contentShape(.circle)
        }
        .buttonStyle(PlayerSymbolButtonStyle(isOn: isOn == true))
        .allowsWindowActivationEvents(true)
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(traits)
    }

    private var traits: AccessibilityTraits {
        switch isOn {
        case .some(true): [.isToggle, .isSelected]
        case .some(false): .isToggle
        case .none: []
        }
    }
}

struct PlayerSymbolButtonStyle: ButtonStyle {
    var isOn = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(ToolbarHover(selected: isOn, isPressed: configuration.isPressed))
            .opacity(isEnabled ? 1 : Self.disabledOpacity)
    }

    private static let disabledOpacity = 0.35
}

struct PlayerTransport: View {
    let session: AppModel.Session
    let metric: Metric

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    struct Metric {
        let skipSide: CGFloat
        let skipGlyph: CGFloat
        let playSide: CGFloat
        let playGlyph: CGFloat
        let spacing: CGFloat

        static let compact = Metric(skipSide: 28, skipGlyph: 13, playSide: 32, playGlyph: 14, spacing: Spacing.xs)
        static let regular = Metric(skipSide: 40, skipGlyph: 18, playSide: 48, playGlyph: 20, spacing: Spacing.l)
    }

    private static let playNudge: CGFloat = 0.06

    private var playback: Playback { session.playback }
    private var radio: RadioPlayer { session.radio }
    private var isRadio: Bool { radio.station != nil }

    var body: some View {
        let isPlaying = isRadio ? radio.isPlaying : playback.isPlaying
        let canSkip = isRadio ? radio.canSwitchStations : playback.track != nil
        let playTitle = isPlaying ? String(localized: "Pause") : String(localized: "Play")
        HStack(spacing: metric.spacing) {
            PlayerSymbolButton(
                title: isRadio ? String(localized: "Previous Station") : String(localized: "Previous"),
                systemImage: "backward.fill", side: metric.skipSide, glyph: metric.skipGlyph
            ) {
                if isRadio { radio.playAdjacentStation(by: -1) } else { playback.previousTrackOrRestart() }
            }
            .disabled(!canSkip)

            Button {
                session.togglePlayback()
            } label: {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: metric.playGlyph, weight: .semibold))
                    .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                    .offset(x: isPlaying ? 0 : metric.playGlyph * Self.playNudge)
                    .frame(width: metric.playSide, height: metric.playSide)
            }
            .buttonStyle(PlayerPlayButtonStyle())
            .allowsWindowActivationEvents(true)
            .help(playTitle)
            .accessibilityLabel(playTitle)

            PlayerSymbolButton(
                title: isRadio ? String(localized: "Next Station") : String(localized: "Next"),
                systemImage: "forward.fill", side: metric.skipSide, glyph: metric.skipGlyph
            ) {
                if isRadio { radio.playAdjacentStation(by: 1) } else { playback.next() }
            }
            .disabled(!canSkip)
        }
    }
}

private struct PlayerPlayButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        let isDark = colorScheme == .dark
        configuration.label
            .foregroundStyle(isDark ? Color.black : Color.white)
            .background(isDark ? Color.white : Color.black, in: .circle)
            .contentShape(.circle)
            .modifier(PlayerPress(isPressed: configuration.isPressed))
    }
}

private struct PlayerPress: ViewModifier {
    let isPressed: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? Self.pressed : (isHovered ? Self.hovered : 1))
            .animation(reduceMotion ? nil : Motion.quick, value: isPressed)
            .animation(reduceMotion ? nil : Motion.quick, value: isHovered)
            .onHover { isHovered = $0 }
    }

    private static let pressed: CGFloat = 0.92
    private static let hovered: CGFloat = 1.05
}

struct PlayerFavoriteButton: View {
    let session: AppModel.Session
    let track: TrackRow
    var side: CGFloat = 26
    var glyph: CGFloat = 13

    var body: some View {
        let row = session.content.row(for: track.id)
        let isStarred = row?.isStarred ?? track.isStarred
        PlayerSymbolButton(
            title: isStarred ? String(localized: "Remove from Favorites") : String(localized: "Add to Favorites"),
            systemImage: isStarred ? "heart.fill" : "heart", side: side, glyph: glyph,
            tint: isStarred ? Palette.favorite : .secondary
        ) {
            let current = session.content.row(for: track.id)?.isStarred ?? track.isStarred
            session.content.setStarred(!current, for: [track.id])
        }
        .symbolBounce(when: isStarred)
        .id(track.id)
        .accessibilityAddTraits(isStarred ? [.isToggle, .isSelected] : .isToggle)
    }
}

struct PlayerShuffleButton: View {
    let playback: Playback
    var side: CGFloat = 26
    var glyph: CGFloat = 12

    var body: some View {
        PlayerSymbolButton(
            title: String(localized: "Shuffle"), systemImage: "shuffle", side: side, glyph: glyph, isOn: playback.isShuffled
        ) {
            playback.setShuffled(!playback.isShuffled)
        }
        .symbolBounce(when: playback.isShuffled)
    }
}

struct PlayerRepeatButton: View {
    let playback: Playback
    var side: CGFloat = 26
    var glyph: CGFloat = 12

    var body: some View {
        PlayerSymbolButton(
            title: Self.label(playback.repeatMode), systemImage: playback.repeatMode == .one ? "repeat.1" : "repeat",
            side: side, glyph: glyph, isOn: playback.repeatMode != .off
        ) {
            playback.cycleRepeatMode()
        }
    }

    private static func label(_ mode: Playback.Queue.RepeatMode) -> String {
        switch mode {
        case .off: String(localized: "Repeat: Off")
        case .all: String(localized: "Repeat: All")
        case .one: String(localized: "Repeat: One")
        }
    }
}

struct PlayerTimeline: View {
    let playback: Playback
    let palette: CoverPalette
    let isLoading: Bool
    var isStacked = false

    @AppStorage(SettingsKey.showsRemainingTime) private var showsRemaining = true
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.25, paused: !playback.isPositionRunning)) { context in
            let position = playback.position(at: context.date)
            if isStacked {
                VStack(spacing: 0) {
                    scrubber(at: position)
                    HStack {
                        elapsed(at: position)
                        Spacer()
                        trailing(at: position)
                    }
                    .padding(.horizontal, ScrubberControl.knobSize / 2)
                }
            } else {
                HStack(spacing: Spacing.xxs) {
                    elapsed(at: position)
                        .frame(minWidth: Self.elapsedWidth, alignment: .trailing)
                    scrubber(at: position)
                    trailing(at: position)
                        .frame(minWidth: Self.trailingWidth, alignment: .leading)
                }
            }
        }
        .font(Self.timeFont)
        .foregroundStyle(.secondary)
    }

    private func scrubber(at position: TimeInterval) -> some View {
        Scrubber(
            entryID: playback.queue.current?.id, position: position, duration: playback.duration, downloaded: playback.downloaded,
            ink: .labelColor, isLoading: isLoading,
            toolbar: ToolbarScrubberStyle(
                accent: palette.isColorful ? NSColor(palette.accent) : .labelColor,
                increasedContrast: contrast == .increased, motion: !reduceMotion
            )
        ) {
            playback.seek(to: $0)
        }
        .fixedSize(horizontal: false, vertical: true)
        .disabled(playback.duration <= 0)
    }

    private func elapsed(at position: TimeInterval) -> some View {
        Text(Formats.trackTime(seconds: Int(position)))
            .accessibilityHidden(true)
    }

    private func trailing(at position: TimeInterval) -> some View {
        let duration = playback.duration
        return Button {
            showsRemaining.toggle()
        } label: {
            Text(showsRemaining
                ? "-" + Formats.trackTime(seconds: Int(max(duration - position, 0)))
                : Formats.trackTime(seconds: Int(duration)))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .allowsWindowActivationEvents(true)
        .help(showsRemaining ? String(localized: "Show total duration") : String(localized: "Show remaining time"))
        .accessibilityLabel(showsRemaining ? String(localized: "Remaining time") : String(localized: "Total duration"))
    }

    private static let timeFont = Font.system(size: 10, weight: .medium).monospacedDigit()
    private static let elapsedWidth: CGFloat = 28
    private static let trailingWidth: CGFloat = 32
}

struct PlayerLiveLine: View {
    let radio: RadioPlayer
    let isLoading: Bool

    var body: some View {
        LiveTrack(status: radio.status, statusText: radio.statusText, isLoading: isLoading, levels: radio.spectrum.levels)
            .frame(height: ScrubberControl.knobSize)
    }
}

struct PlayerLoading: ViewModifier {
    let isLoading: Bool
    @Binding var isShown: Bool

    func body(content: Content) -> some View {
        content.task(id: isLoading) {
            guard isLoading else {
                isShown = false
                return
            }
            try? await Task.sleep(for: Self.patience)
            guard !Task.isCancelled else { return }
            isShown = true
        }
    }

    private static let patience = Duration.milliseconds(300)
}

extension AppModel.Session {
    var isLoadingPlayback: Bool {
        radio.isActive ? radio.status == .loading : playback.status == .loading
    }
}
#endif
