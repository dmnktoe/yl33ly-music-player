#if os(macOS)
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct QueueList: View {
    let session: AppModel.Session

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection: Set<Int> = []

    private var playback: Playback { session.playback }

    private static let limit = 200
    private static let width: CGFloat = 360
    private static let listHeight: CGFloat = 380
    private static let headerHeight: CGFloat = 40

    var body: some View {
        let upcoming = Array(playback.queue.upcoming)
        let shown = Array(upcoming.prefix(Self.limit))
        let rows = Dictionary(
            session.content.rows(for: Set(shown.map(\.trackID))).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }
        )

        VStack(spacing: 0) {
            if let current = playback.queue.current, let track = playback.track {
                nowPlaying(track, entryID: current.id)
            }
            if let mix = playback.endlessMix {
                endlessMix(mix)
            }
            header(upcoming: upcoming)

            if shown.isEmpty, playback.isFindingSimilarSongs {
                ProgressView("Finding Similar Songs…")
                    .controlSize(.small)
                    .padding(.vertical, Spacing.xl)
            } else if shown.isEmpty {
                ContentUnavailableView(
                    "No Upcoming Songs", systemImage: "music.note.list",
                    description: Text(emptyNote)
                )
                .padding(.top, Spacing.s)
                .padding(.bottom, Spacing.xl)
                .fixedSize(horizontal: false, vertical: true)
            } else {
                Divider()
                List(selection: $selection) {
                    ForEach(shown) { entry in
                        QueueRow(track: rows[entry.trackID], covers: session.covers, isMovable: true)
                    }
                    .onDelete { offsets in
                        playback.removeFromQueue(Set(offsets.map { shown[$0].id }))
                    }
                    .onMove { offsets, destination in
                        let following = upcoming.indices.contains(destination) ? upcoming[destination].id : nil
                        playback.moveInQueue(Set(offsets.map { shown[$0].id }), before: following)
                    }
                    if upcoming.count > shown.count {
                        Text("and \((upcoming.count - shown.count).formatted()) more")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .listStyle(.inset)
                .contextMenu(forSelectionType: Int.self) { ids in
                    Group {
                        if ids.count == 1, let id = ids.first {
                            Button("Play Now", systemImage: "play.fill") { playback.jump(to: id) }
                        }
                        if !ids.isEmpty {
                            Button("Remove from Up Next", systemImage: "minus.circle") { playback.removeFromQueue(ids) }
                        }
                    }
                    .labelStyle(.titleAndIcon)
                } primaryAction: { ids in
                    if let id = ids.first { playback.jump(to: id) }
                }
                .onDeleteCommand {
                    playback.removeFromQueue(selection)
                    selection = []
                }
                .frame(height: Self.listHeight)
                .animation(reduceMotion ? nil : Motion.standard, value: shown.map(\.id))
            }
        }
        .frame(width: Self.width)
    }

    private func nowPlaying(_ track: TrackRow, entryID: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Now Playing")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ZStack {
                QueueRow(track: track, covers: session.covers, isPlaying: playback.isPlaying, levels: playback.spectrum.levels)
                    .id(entryID)
                    .transition(.opacity)
            }
            .animation(reduceMotion ? nil : Motion.standard, value: entryID)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.top, Spacing.m)
        .padding(.bottom, Spacing.s)
    }

    private func header(upcoming: [Playback.Queue.Entry]) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            Text("Up Next")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if !upcoming.isEmpty {
                Text(verbatim: summary(of: upcoming))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }
            Spacer(minLength: Spacing.s)
            if !upcoming.isEmpty {
                Button("Clear") {
                    withAnimation(reduceMotion ? nil : Motion.standard) { playback.clearUpcoming() }
                }
                .buttonStyle(.borderless)
            }
        }
        .frame(minHeight: Self.headerHeight)
        .padding(.horizontal, Spacing.l)
    }

    private func summary(of upcoming: [Playback.Queue.Entry]) -> String {
        Formats.count(upcoming.count, one: String(localized: "song"), many: String(localized: "songs"))
            + " · " + Formats.totalDuration(seconds: session.content.rows(for: upcoming.lazy.map(\.trackID)).reduce(0) { $0 + $1.duration })
    }

    private func endlessMix(_ mix: EndlessMix) -> some View {
        HStack(spacing: Spacing.m) {
            EndlessMixTile(
                coverID: session.content.artistCovers.coverArt(artistKey: mix.artistKey), covers: session.covers
            )
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Endless Mix")
                    .textShimmer(isActive: playback.isPlaying)
                Text("Based on “\(mix.name)”")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            Button("Stop") {
                withAnimation(reduceMotion ? nil : Motion.standard) { playback.endEndlessMix() }
            }
            .buttonStyle(.borderless)
            .help("Stop Endless Mix")
            .accessibilityLabel("Stop Endless Mix")
        }
        .padding(.horizontal, Spacing.l)
        .padding(.bottom, Spacing.s)
    }

    private var emptyNote: String {
        switch playback.repeatMode {
        case .off: String(localized: "Playback stops after the current song.")
        case .all: String(localized: "After that, the queue starts again from the beginning.")
        case .one: String(localized: "The current song repeats.")
        }
    }
}

private struct QueueRow: View {
    let track: TrackRow?
    let covers: CoverArtCache
    var isPlaying: Bool?
    var levels: () -> [Float]? = { nil }
    var isMovable = false

    @State private var isHovered = false

    private var showsHandle: Bool { isMovable && isHovered }

    private static let levelSide: CGFloat = 14

    var body: some View {
        HStack(spacing: Spacing.m) {
            CoverView(id: track?.coverArt, size: .thumbnail, covers: covers)
                .frame(width: CoverMetric.row, height: CoverMetric.row)
                .clipShape(.rect(cornerRadius: Radius.thumbnail))
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(track?.title ?? String(localized: "Unknown Song"))
                    .foregroundStyle(isPlaying == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.tint))
                Text([track?.artist, track?.album].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " — "))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            if let isPlaying {
                LiveLevelIndicator(isAnimating: isPlaying, levels: levels)
                    .foregroundStyle(.secondary)
                    .frame(width: Self.levelSide, height: Self.levelSide)
            }
            ZStack(alignment: .trailing) {
                Text(Formats.trackTime(seconds: track?.duration ?? 0))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .opacity(showsHandle ? 0 : 1)
                Image(systemName: "line.3.horizontal")
                    .foregroundStyle(.secondary)
                    .opacity(showsHandle ? 1 : 0)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .combine)
    }
}
#endif
