#if os(iOS)
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct NowPlayingScreen: View {
    let session: AppModel.Session

    @Environment(Navigator.self) private var navigator: Navigator?
    @State private var showsQueue = false
    @State private var showsLyrics = false
    @State private var showsDevices = false
    @State private var remote = RemoteControl.shared

    private var playback: Playback { session.playback }

    var body: some View {
        PlayerStage(coverID: playback.track?.coverArt, covers: session.covers, isPlaying: playback.isPlaying) {
            controls
        }
        .environment(\.colorScheme, .dark)
        .tint(.white)
        .sheet(isPresented: $showsQueue) {
            QueueScreen(session: session)
                .presentationDetents([.medium, .large])
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showsLyrics) {
            LyricsScreen(session: session)
                .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showsDevices) {
            RemoteDevicesSheet(session: session)
                .preferredColorScheme(.dark)
        }
        .task(id: playback.track?.id) {
            guard let track = playback.track else { return }
            await MenuIcon.preload(track, in: session)
        }
    }

    @ViewBuilder
    private var controls: some View {
        titleRow
        PlayerScrubber { PlayerTimeline(playback) }
            .id(playback.queue.current?.id)
        transport
        VolumeSlider()
        bottomRow
    }

    private var titleLine: some View {
        let albumID = playback.track?.albumID
        return Button {
            if let albumID { navigator?.show(.album(albumID)) }
        } label: {
            MarqueeText(
                text: playback.track?.title ?? String(localized: "Not Playing"),
                style: .title3, weight: .semibold
            )
            .allowsHitTesting(false)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(navigator == nil || albumID == nil)
        .accessibilityLabel(Text(playback.track?.title ?? String(localized: "Not Playing")))
        .accessibilityHint(Text("Go to Album"))
    }

    @ViewBuilder
    private func artistLine(_ track: TrackRow) -> some View {
        let artists = track.linkedArtists
        let label = MarqueeText(text: track.creditedArtistNames, style: .title3, color: .secondaryLabel)
            .allowsHitTesting(false)
            .contentShape(.rect)
        Group {
            if artists.count > 1 {
                Menu {
                    ForEach(artists) { artist in
                        Button {
                            navigator?.show(.artist(key: artist.key, name: artist.name))
                        } label: {
                            Label { Text(verbatim: artist.name) } icon: { MenuIcon.artist(artist, in: session) }
                        }
                    }
                } label: {
                    label
                }
                .menuIndicator(.hidden)
            } else {
                Button {
                    if let artist = artists.first {
                        navigator?.show(.artist(key: artist.key, name: artist.name))
                    }
                } label: {
                    label
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(navigator == nil)
        .accessibilityLabel(Text(track.creditedArtistNames))
        .accessibilityHint(Text("Go to Artist"))
    }

    private var titleRow: some View {
        HStack(spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                titleLine
                if let track = playback.track {
                    artistLine(track)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let track = playback.track {
                let row = session.content.row(for: track.id) ?? track
                PlayerFavoriteHeart(isStarred: row.isStarred) {
                    session.content.setStarred($0, for: [row.id])
                }
                .id(row.id)
                Menu {
                    TrackMenu(track: row, session: session)
                } label: {
                    Label("More", systemImage: "ellipsis")
                        .modifier(PlayerCircleLabel())
                }
            }
        }
        .labelStyle(.iconOnly)
    }

    private var transport: some View {
        HStack {
            Spacer()
            Button("Previous", systemImage: "backward.fill") { playback.previous() }
                .font(.title)
            Spacer()
            Button(
                playback.isPlaying ? "Pause" : "Play",
                systemImage: playback.isPlaying ? "pause.fill" : "play.fill"
            ) {
                playback.togglePlayPause()
            }
            .font(.system(size: Self.playSymbolSize))
            .frame(width: Self.playButtonSide, height: Self.playButtonSide)
            .contentTransition(.symbolEffect(.replace, options: .speed(Self.playSymbolSpeed)))
            Spacer()
            Button("Next", systemImage: "forward.fill") { playback.next() }
                .font(.title)
            Spacer()
        }
        .labelStyle(.iconOnly)
        .foregroundStyle(.primary)
        .disabled(playback.track == nil)
    }

    private var bottomRow: some View {
        HStack {
            Button("Shuffle", systemImage: "shuffle") {
                playback.setShuffled(!playback.isShuffled)
            }
            .symbolBounce(when: playback.isShuffled)
            .buttonStyle(PlayerToggleStyle(isOn: playback.isShuffled))
            .accessibilityValue(playback.isShuffled ? "On" : "Off")
            Spacer()
            Button("Repeat", systemImage: playback.repeatMode == .one ? "repeat.1" : "repeat") {
                playback.cycleRepeatMode()
            }
            .symbolReplacement()
            .symbolBounce(when: playback.repeatMode != .off)
            .buttonStyle(PlayerToggleStyle(isOn: playback.repeatMode != .off))
            .accessibilityValue(repeatDescription)
            Spacer()
            RoutePickerButton()
                .frame(width: Self.routeSide, height: Self.routeSide)
                .accessibilityLabel("Output Device")
            if !remote.devices.isEmpty {
                Spacer()
                Button("Devices", systemImage: "macbook.and.iphone") { showsDevices = true }
                    .buttonStyle(PlayerToggleStyle(isOn: false))
            }
            Spacer()
            Button("Lyrics", systemImage: "quote.bubble") { showsLyrics = true }
                .buttonStyle(PlayerToggleStyle(isOn: false))
                .disabled(playback.track == nil)
            Spacer()
            Button("Up Next", systemImage: "list.bullet") { showsQueue = true }
                .buttonStyle(PlayerToggleStyle(isOn: false))
        }
        .labelStyle(.iconOnly)
        .font(.title3)
        .sensoryFeedback(.selection, trigger: playback.isShuffled)
        .sensoryFeedback(.selection, trigger: playback.repeatMode)
    }

    private var repeatDescription: String {
        switch playback.repeatMode {
        case .off: String(localized: "Off")
        case .all: String(localized: "All")
        case .one: String(localized: "One Song")
        }
    }

    private static let playSymbolSize: CGFloat = 48
    private static let playSymbolSpeed = 2.0
    private static let playButtonSide: CGFloat = 64
    private static let routeSide: CGFloat = 28
}
#endif
