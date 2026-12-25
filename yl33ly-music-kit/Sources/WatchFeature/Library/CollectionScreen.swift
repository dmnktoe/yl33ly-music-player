#if os(watchOS)
import NowPlayingShare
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
    @State private var tint: WidgetTint?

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
        .containerBackground(for: .navigation) {
            LinearGradient(
                colors: [(tint ?? .brand).shade.opacity(Self.backdropOpacity), .black], startPoint: .top, endPoint: .center
            )
            .animation(Motion.standard, value: tint)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NowPlayingButton()
            }
        }
        .task(id: model.isReachable) {
            await load()
        }
        .task(id: list?.cover) {
            guard let id = list?.cover else { return }
            tint = await model.covers.cover(id: id, pixels: WatchWire.artworkPixels)?.tint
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
                HeaderButton(
                    systemImage: isPlayingAlbum ? "pause.fill" : "play.fill",
                    title: isPlayingAlbum ? WatchCopy.pause : WatchCopy.play, tint: tint ?? .brand
                ) {
                    play(startAt: nil, shuffled: false)
                }
                HeaderButton(systemImage: "shuffle", title: WatchCopy.shuffle) {
                    play(startAt: nil, shuffled: true)
                }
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
    private static let backdropOpacity = 0.6
}

private struct HeaderButton: View {
    let systemImage: String
    let title: String
    var tint: WidgetTint?
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: Self.glyph, weight: .semibold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .background(fill, in: .rect(cornerRadius: Self.radius, style: .continuous))
        }
        .buttonStyle(PressStyle())
        .opacity(isEnabled ? 1 : Self.disabledOpacity)
        .accessibilityLabel(Text(title))
    }

    private var fill: AnyShapeStyle {
        guard let tint else { return AnyShapeStyle(.white.opacity(Self.fill)) }
        return AnyShapeStyle(LinearGradient(colors: [tint.glow, tint.shade], startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private static let height: CGFloat = 40
    private static let glyph: CGFloat = 16
    private static let radius: CGFloat = 14
    private static let fill = 0.14
    private static let disabledOpacity = 0.35
}
#endif
