#if os(watchOS)
import SwiftUI
import Tokens
import WatchLink

struct QueueScreen: View {
    @Environment(WatchModel.self) private var model

    @State private var queue: WatchQueue?
    @State private var didFail = false

    private struct Trigger: Hashable {
        let itemID: String?
        let upcomingCount: Int
        let isShuffled: Bool
        let isReachable: Bool
    }

    var body: some View {
        let player = model.player
        List {
            Section {
                modes(player)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            if let current = queue?.current {
                Section {
                    TrackLine(track: current.track, isCurrent: true, isPlaying: player.isPlaying)
                } header: {
                    Text(WatchCopy.nowPlaying)
                }
            }
            Section {
                upcoming
            } header: {
                Text(WatchCopy.upNext)
            }
        }
        .navigationTitle(WatchCopy.upNext)
        .task(id: Trigger(
            itemID: player.item?.id, upcomingCount: player.upcomingCount, isShuffled: player.isShuffled,
            isReachable: model.isReachable
        )) {
            await load()
        }
    }

    @ViewBuilder
    private var upcoming: some View {
        if let queue {
            if queue.upcoming.isEmpty {
                Text(WatchCopy.noUpcomingSongs)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(queue.upcoming) { entry in
                    Button {
                        WatchHaptics.click()
                        Task { await model.perform(.jump(entryID: entry.id)) }
                    } label: {
                        TrackLine(track: entry.track)
                    }
                }
                if queue.hiddenCount > 0 {
                    Text(WatchCopy.more(queue.hiddenCount))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
            }
        } else if didFail {
            LoadFailure { await load() }
        } else {
            ProgressView()
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
        }
    }

    private func modes(_ player: WatchPlayer) -> some View {
        HStack(spacing: Spacing.s) {
            ModeTile(systemImage: "shuffle", title: WatchCopy.shuffle, isOn: player.isShuffled) {
                Task { await model.perform(.setShuffled(!player.isShuffled)) }
            }
            ModeTile(
                systemImage: player.repeatMode == .one ? "repeat.1" : "repeat",
                title: WatchCopy.repeatTitle(player.repeatMode), isOn: player.repeatMode != .off
            ) {
                Task { await model.perform(.setRepeatMode(player.repeatMode.next)) }
            }
        }
    }

    private func load() async {
        if let loaded = await model.queue() {
            queue = loaded
            didFail = false
        } else {
            didFail = queue == nil
        }
    }
}

private struct ModeTile: View {
    let systemImage: String
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button {
            WatchHaptics.click()
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: Self.glyph, weight: .semibold))
                .foregroundStyle(isOn ? AnyShapeStyle(Palette.onAccent) : AnyShapeStyle(.primary))
                .contentTransition(.symbolEffect(.replace))
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .background(
                    isOn ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(.white.opacity(Self.fill)),
                    in: .rect(cornerRadius: Self.radius, style: .continuous)
                )
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private static let height: CGFloat = 40
    private static let glyph: CGFloat = 16
    private static let radius: CGFloat = 14
    private static let fill = 0.14
}
#endif
