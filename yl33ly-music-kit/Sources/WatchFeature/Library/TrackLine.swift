#if os(watchOS)
import SwiftUI
import Tokens
import WatchLink

struct TrackLine: View {
    let track: WatchTrack
    var isCurrent = false
    var isPlaying = false

    var body: some View {
        HStack(spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: 0) {
                Text(track.title)
                    .font(.body)
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                    .lineLimit(1)
                if !track.artist.isEmpty {
                    Text(track.artist)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if isCurrent {
                LevelBars(isAnimating: isPlaying)
                    .foregroundStyle(.tint)
            } else if track.isStarred {
                Image(systemName: "heart.fill")
                    .font(.caption2)
                    .foregroundStyle(Palette.favorite)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
    }
}

struct LoadFailure: View {
    let retry: () async -> Void

    @Environment(WatchModel.self) private var model

    var body: some View {
        VStack(spacing: Spacing.s) {
            Text(model.isReachable ? WatchCopy.couldNotLoad : WatchCopy.notConnected)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(WatchCopy.tryAgain) {
                Task { await retry() }
            }
        }
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
    }
}

struct NowPlayingButton: View {
    @Environment(WatchModel.self) private var model
    @Environment(WatchNavigator.self) private var navigator

    var body: some View {
        if model.player.item != nil {
            Button {
                navigator.showPlayer()
            } label: {
                LevelBars(isAnimating: model.player.isPlaying)
                    .foregroundStyle(.primary)
            }
            .tint(.clear)
            .accessibilityLabel(Text(WatchCopy.nowPlaying))
        }
    }
}
#endif
