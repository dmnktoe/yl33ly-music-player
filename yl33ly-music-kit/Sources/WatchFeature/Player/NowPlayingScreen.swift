#if os(watchOS)
import SwiftUI
import Tokens
import WatchLink

struct NowPlayingScreen: View {
    @Environment(WatchModel.self) private var model
    @Environment(WatchNavigator.self) private var navigator

    var body: some View {
        let player = model.player
        Group {
            if let item = player.item {
                VStack(spacing: 0) {
                    header(item)
                    Spacer(minLength: Spacing.xs)
                    TransportControls(player: player)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Spacing.s)
            } else {
                idle
            }
        }
        .containerBackground(for: .navigation) {
            PlayerBackdrop(artwork: player.item == nil ? nil : model.artwork)
        }
        .toolbar {
            if let item = player.item {
                ToolbarItemGroup(placement: .bottomBar) {
                    if item.isLive {
                        Spacer()
                        Button {
                            navigator.open(.stations)
                        } label: {
                            Image(systemName: "dot.radiowaves.left.and.right")
                                .foregroundStyle(.primary)
                        }
                        .tint(.clear)
                        .accessibilityLabel(Text(WatchCopy.radio))
                    } else {
                        FavoriteButton(item: item)
                        Spacer()
                        Button {
                            navigator.open(.queue)
                        } label: {
                            Image(systemName: "list.bullet")
                                .foregroundStyle(.primary)
                        }
                        .tint(.clear)
                        .accessibilityLabel(Text(WatchCopy.upNext))
                    }
                }
            }
        }
    }

    private func header(_ item: WatchNowPlaying) -> some View {
        HStack(spacing: Spacing.s) {
            CoverImage(
                id: item.cover, pixels: WatchWire.artworkPixels,
                systemImage: item.isLive ? "dot.radiowaves.left.and.right" : "music.note"
            )
            .frame(width: Self.cover, height: Self.cover)
            .elevation(.tile)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(Self.titleScale)
                HStack(spacing: Spacing.xs) {
                    if item.isLive { LiveBadge() }
                    Text(item.subtitle)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(Emphasis.secondaryOnArtwork))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            CompanionVolume()
                .frame(width: Self.volume, height: Self.volume)
                .accessibilityLabel(Text(WatchCopy.volume))
        }
        .accessibilityElement(children: .contain)
    }

    private var idle: some View {
        VStack(spacing: Spacing.s) {
            Image(systemName: "music.note")
                .font(.title2)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(WatchCopy.notPlaying)
                .font(.headline)
            Text(WatchCopy.chooseMusic)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, Spacing.s)
    }

    private static let cover: CGFloat = 40
    private static let volume: CGFloat = 46
    private static let titleScale: CGFloat = 0.8
}

struct LiveBadge: View {
    var body: some View {
        HStack(spacing: Spacing.xxs) {
            Circle()
                .fill(.red)
                .frame(width: Self.dot, height: Self.dot)
            Text(WatchCopy.live)
                .font(.system(size: Self.textSize, weight: .bold))
                .textCase(.uppercase)
        }
        .padding(.horizontal, Spacing.xs)
        .padding(.vertical, Self.inset)
        .background(.white.opacity(Self.fill), in: .capsule)
    }

    private static let dot: CGFloat = 5
    private static let textSize: CGFloat = 10
    private static let inset: CGFloat = 1
    private static let fill = 0.2
}

private struct FavoriteButton: View {
    let item: WatchNowPlaying

    @Environment(WatchModel.self) private var model

    var body: some View {
        Button {
            let isStarred = !item.isStarred
            if isStarred { WatchHaptics.success() } else { WatchHaptics.click() }
            Task { await model.perform(.setFavorite(trackID: item.id, isStarred: isStarred)) }
        } label: {
            Image(systemName: item.isStarred ? "heart.fill" : "heart")
                .foregroundStyle(item.isStarred ? AnyShapeStyle(Palette.favorite) : AnyShapeStyle(.primary))
                .symbolEffect(.bounce, value: item.isStarred)
        }
        .tint(.clear)
        .accessibilityLabel(Text(item.isStarred ? WatchCopy.removeFromFavorites : WatchCopy.addToFavorites))
    }
}

private struct TransportControls: View {
    let player: WatchPlayer

    @Environment(WatchModel.self) private var model

    private var isLive: Bool { player.item?.isLive == true }

    var body: some View {
        HStack(spacing: 0) {
            skip(
                "backward.fill", title: isLive ? WatchCopy.previousStation : WatchCopy.previous, isEnabled: player.canGoBack,
                request: .previous
            )
            Spacer(minLength: 0)
            PlayButton(player: player) {
                send(.togglePlayPause)
            }
            Spacer(minLength: 0)
            skip("forward.fill", title: isLive ? WatchCopy.nextStation : WatchCopy.next, isEnabled: player.canSkip, request: .next)
        }
    }

    private func skip(_ systemImage: String, title: String, isEnabled: Bool, request: WatchRequest) -> some View {
        Button {
            send(request)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: Self.skipGlyph, weight: .semibold))
                .frame(width: Self.skipSide, height: Self.skipSide)
                .contentShape(.circle)
        }
        .buttonStyle(PressStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : Self.disabledOpacity)
        .accessibilityLabel(Text(title))
    }

    private func send(_ request: WatchRequest) {
        WatchHaptics.click()
        Task { await model.perform(request) }
    }

    private static let skipSide: CGFloat = 46
    private static let skipGlyph: CGFloat = 20
    private static let disabledOpacity = 0.35
}

private struct PlayButton: View {
    let player: WatchPlayer
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(.white.opacity(Self.fill))
                ring
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: Self.glyph, weight: .bold))
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(width: Self.side, height: Self.side)
            .contentShape(.circle)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(player.isPlaying ? WatchCopy.pause : WatchCopy.play))
    }

    @ViewBuilder
    private var ring: some View {
        if player.status == .loading {
            SpinningRing(lineWidth: Self.lineWidth)
        } else if player.item?.isLive != true {
            TimelineView(.periodic(from: .now, by: Self.tick)) { context in
                ProgressRing(progress: player.progress(at: context.date) ?? 0, lineWidth: Self.lineWidth)
            }
        }
    }

    private static let side: CGFloat = 62
    private static let glyph: CGFloat = 24
    private static let lineWidth: CGFloat = 3
    private static let fill = 0.16
    private static let tick: TimeInterval = 1
}
#endif
