#if os(iOS)
import DesignSystem
import RemoteLink
import yl33lyMusicCore
import SwiftUI
import Tokens

struct RemoteNowPlayingScreen: View {
    let session: AppModel.Session
    let device: RemoteDevice

    @Environment(Navigator.self) private var navigator: Navigator?
    @State private var showsQueue = false
    @State private var showsDevices = false

    private var player: RemotePlayer { device.player }

    var body: some View {
        PlayerStage(coverID: player.track?.cover, covers: session.covers, isPlaying: player.isPlaying) {
            controls
        }
        .overlay(alignment: .top) { deviceChip }
        .environment(\.colorScheme, .dark)
        .tint(.white)
        .sheet(isPresented: $showsQueue) {
            RemoteQueueScreen(session: session, device: device)
                .presentationDetents([.medium, .large])
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showsDevices) {
            RemoteDevicesSheet(session: session)
                .preferredColorScheme(.dark)
        }
    }

    @ViewBuilder
    private var controls: some View {
        titleRow
        if player.isLive {
            liveRow
        } else {
            PlayerScrubber { timeline }
                .id(player.entryID)
        }
        transport
        RemoteVolumeSlider(device: device)
        bottomRow
    }

    private var timeline: PlayerTimeline {
        let shown = device.shown
        return PlayerTimeline(
            duration: shown.duration, isRunning: shown.player.rate != 0, isLoading: shown.player.status == .loading,
            isEnabled: shown.player.track != nil, downloaded: nil,
            position: { shown.seconds(at: $0) }, seek: { [device] in device.send(.seek(seconds: $0)) }
        )
    }

    // MARK: - Device

    private var deviceChip: some View {
        Button {
            showsDevices = true
        } label: {
            HStack(spacing: Spacing.s) {
                Image(systemName: RemoteDevicesSheet.symbol(for: device.name))
                Text(verbatim: device.name)
                    .lineLimit(1)
                RemoteLevelIndicator(device: device)
                    .frame(width: Self.levelSide, height: Self.levelSide)
                    .opacity(player.isPlaying ? 1 : Emphasis.secondaryOnArtwork)
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.s)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
        .padding(.top, Self.chipDrop)
        .padding(.horizontal, Spacing.xl)
        .accessibilityLabel(Text("Playing on \(device.name)"))
        .accessibilityHint(Text("Devices"))
    }

    // MARK: - Title

    private var titleRow: some View {
        HStack(spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                titleLine
                if let track = player.track, !track.artist.isEmpty {
                    MarqueeText(text: track.artist, style: .title3, color: .secondaryLabel)
                        .allowsHitTesting(false)
                        .accessibilityLabel(Text(track.artist))
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let track = player.track, !track.isLive {
                PlayerFavoriteHeart(isStarred: track.isStarred) { isStarred in
                    setFavorite(isStarred, track: track)
                }
                .id(track.id)
            }
        }
        .labelStyle(.iconOnly)
    }

    private var titleLine: some View {
        let title = player.track?.title ?? String(localized: "Not Playing")
        let albumID = player.track.flatMap { track in
            session.content.row(for: track.id) == nil ? nil : track.albumID
        }
        return Button {
            if let albumID { navigator?.show(.album(albumID)) }
        } label: {
            MarqueeText(text: title, style: .title3, weight: .semibold)
                .allowsHitTesting(false)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(navigator == nil || albumID == nil)
        .accessibilityLabel(Text(title))
        .accessibilityHint(Text("Go to Album"))
    }

    private func setFavorite(_ isStarred: Bool, track: RemoteTrack) {
        device.send(.setFavorite(trackID: track.id, isStarred: isStarred))
        if let row = session.content.row(for: track.id), row.isStarred != isStarred {
            session.content.setStarred(isStarred, for: [row.id])
        }
    }

    private var liveRow: some View {
        HStack(spacing: Spacing.s) {
            RemoteLevelIndicator(device: device)
                .frame(width: Self.levelSide, height: Self.levelSide)
            Text("Live")
                .font(.caption.weight(.semibold))
            Spacer()
        }
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Controls

    private var transport: some View {
        HStack {
            Spacer()
            Button("Previous", systemImage: "backward.fill") { device.send(.previous) }
                .font(.title)
                .disabled(player.track == nil)
            Spacer()
            Button(
                player.isPlaying ? "Pause" : "Play",
                systemImage: player.isPlaying ? "pause.fill" : "play.fill"
            ) {
                device.send(.setPlaying(!player.isPlaying))
            }
            .font(.system(size: Self.playSymbolSize))
            .frame(width: Self.playButtonSide, height: Self.playButtonSide)
            .contentTransition(.symbolEffect(.replace, options: .speed(Self.playSymbolSpeed)))
            Spacer()
            Button("Next", systemImage: "forward.fill") { device.send(.next) }
                .font(.title)
                .disabled(player.track == nil)
            Spacer()
        }
        .labelStyle(.iconOnly)
        .foregroundStyle(.primary)
    }

    private var bottomRow: some View {
        HStack {
            Button("Shuffle", systemImage: "shuffle") {
                device.send(.setShuffled(!player.isShuffled))
            }
            .symbolBounce(when: player.isShuffled)
            .buttonStyle(PlayerToggleStyle(isOn: player.isShuffled))
            .accessibilityValue(player.isShuffled ? "On" : "Off")
            .disabled(player.isLive)
            Spacer()
            Button("Repeat", systemImage: player.repeatMode == .one ? "repeat.1" : "repeat") {
                device.send(.setRepeatMode(player.repeatMode.next))
            }
            .symbolReplacement()
            .symbolBounce(when: player.repeatMode != .off)
            .buttonStyle(PlayerToggleStyle(isOn: player.repeatMode != .off))
            .accessibilityValue(repeatDescription)
            .disabled(player.isLive)
            Spacer()
            Button("Devices", systemImage: "macbook.and.iphone") { showsDevices = true }
                .buttonStyle(PlayerToggleStyle(isOn: true))
            Spacer()
            Button("Up Next", systemImage: "list.bullet") { showsQueue = true }
                .buttonStyle(PlayerToggleStyle(isOn: false))
                .disabled(player.track == nil || player.isLive)
        }
        .labelStyle(.iconOnly)
        .font(.title3)
        .sensoryFeedback(.selection, trigger: player.isShuffled)
        .sensoryFeedback(.selection, trigger: player.repeatMode)
    }

    private var repeatDescription: String {
        switch player.repeatMode {
        case .off: String(localized: "Off")
        case .all: String(localized: "All")
        case .one: String(localized: "One Song")
        }
    }

    private static let playSymbolSize: CGFloat = 48
    private static let playSymbolSpeed = 2.0
    private static let playButtonSide: CGFloat = 64
    private static let levelSide: CGFloat = 12
    private static let chipDrop: CGFloat = 36
}
#endif
