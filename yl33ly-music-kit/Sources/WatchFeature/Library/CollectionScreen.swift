#if os(watchOS)
import SwiftUI
import Tokens
import WatchLink

struct CollectionScreen: View {
    let collection: WatchCollection
    let title: String

    @Environment(WatchModel.self) private var model
    @Environment(WatchNavigator.self) private var navigator

    @State private var list: WatchTrackList?
    @State private var didFail = false

    var body: some View {
        List {
            if let list {
                header(list)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                if list.tracks.isEmpty {
                    Text(WatchCopy.noSongs)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
                ForEach(Array(list.tracks.enumerated()), id: \.offset) { index, track in
                    Button {
                        play(startAt: index, shuffled: false)
                    } label: {
                        TrackLine(track: track, isCurrent: model.player.item?.id == track.id, isPlaying: model.player.isPlaying)
                    }
                }
                if list.hiddenCount > 0 {
                    Text(WatchCopy.more(list.hiddenCount))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
            } else if didFail {
                LoadFailure { await load() }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NowPlayingButton()
            }
        }
        .task(id: model.isReachable) {
            await load()
        }
    }

    private var isPlayingAlbum: Bool {
        guard case .album(let id) = collection else { return false }
        return model.player.isPlaying && model.player.item?.albumID == id
    }

    private func header(_ list: WatchTrackList) -> some View {
        VStack(spacing: Spacing.s) {
            CoverImage(id: list.cover, pixels: WatchWire.artworkPixels, cornerRadius: Radius.tile, systemImage: "music.note.list")
                .frame(width: Self.cover, height: Self.cover)
                .elevation(.tile)
            VStack(spacing: 0) {
                if !list.subtitle.isEmpty {
                    Text(list.subtitle)
                        .font(.footnote)
                        .lineLimit(1)
                }
                Text(WatchCopy.songs(list.total))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: Spacing.s) {
                Button {
                    play(startAt: nil, shuffled: false)
                } label: {
                    Image(systemName: isPlayingAlbum ? "pause.fill" : "play.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel(Text(isPlayingAlbum ? WatchCopy.pause : WatchCopy.play))
                Button {
                    play(startAt: nil, shuffled: true)
                } label: {
                    Image(systemName: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(Text(WatchCopy.shuffle))
            }
            .disabled(list.tracks.isEmpty)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, Spacing.xs)
    }

    private func play(startAt index: Int?, shuffled: Bool) {
        let pauses = isPlayingAlbum && index == nil && !shuffled
        WatchHaptics.start()
        Task {
            let didPlay = await model.perform(.play(collection, startAt: index, shuffled: shuffled))
            if didPlay, !pauses { navigator.showPlayer() }
        }
    }

    private func load() async {
        if let loaded = await model.tracks(of: collection) {
            list = loaded
            didFail = false
        } else {
            didFail = list == nil
        }
    }

    private static let cover: CGFloat = 84
}
#endif
