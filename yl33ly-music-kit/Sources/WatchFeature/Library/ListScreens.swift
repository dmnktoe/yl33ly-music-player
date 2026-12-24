#if os(watchOS)
import SwiftUI
import Tokens
import WatchLink

struct PlaylistsScreen: View {
    @Environment(WatchModel.self) private var model

    var body: some View {
        List(model.library.playlists) { playlist in
            NavigationLink(value: WatchRoute.collection(.playlist(playlist.id), title: playlist.title)) {
                HStack(spacing: Spacing.s) {
                    CoverImage(id: playlist.cover, systemImage: "music.note.list")
                        .frame(width: Self.cover, height: Self.cover)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(playlist.title)
                            .lineLimit(1)
                        if let count = playlist.count {
                            Text(WatchCopy.songs(count))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(WatchCopy.playlists)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NowPlayingButton()
            }
        }
    }

    private static let cover: CGFloat = 36
}

struct StationsScreen: View {
    @Environment(WatchModel.self) private var model
    @Environment(WatchNavigator.self) private var navigator

    var body: some View {
        let player = model.player
        List(model.library.stations) { station in
            let isCurrent = player.item?.id == WatchNowPlaying.stationItemID(station.id)
            Button {
                WatchHaptics.start()
                Task {
                    if await model.perform(.playStation(station.id)) { navigator.showPlayer() }
                }
            } label: {
                HStack(spacing: Spacing.s) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text(station.title)
                        .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if isCurrent {
                        LevelBars(isAnimating: player.isPlaying)
                            .foregroundStyle(.tint)
                    }
                }
            }
        }
        .navigationTitle(WatchCopy.radio)
    }
}
#endif
