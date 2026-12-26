#if os(iOS)
import AudioEngine
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct QueueScreen: View {
    let session: AppModel.Session

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let limit = 200
    private static let levelSide: CGFloat = 14

    private var playback: Playback { session.playback }

    private struct Item: Identifiable {
        let entry: Playback.Queue.Entry
        let track: TrackRow

        var id: Int { entry.id }
    }

    var body: some View {
        let upcoming = playback.queue.upcoming
        let content = session.content
        let current = playback.queue.current.flatMap { entry in
            playback.track.map { Item(entry: entry, track: $0) }
        }
        let shown = upcoming.prefix(Self.limit).compactMap { entry in
            content.row(for: entry.trackID).map { Item(entry: entry, track: $0) }
        }

        NavigationStack {
            List {
                if let current {
                    Section {
                        ZStack {
                            TrackLabel(track: current.track, covers: session.covers, isCurrent: true) {
                                LiveLevelIndicator(isAnimating: playback.isPlaying, levels: playback.spectrum.levels)
                                    .foregroundStyle(.secondary)
                                    .frame(width: Self.levelSide, height: Self.levelSide)
                            }
                            .id(current.id)
                            .transition(.opacity)
                        }
                        .animation(reduceMotion ? nil : Motion.standard, value: current.id)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        if let mix = playback.endlessMix {
                            endlessMix(mix)
                        }
                    } header: {
                        sectionHeader("Now Playing")
                    }
                    .listSectionSeparator(.hidden)
                }
                if shown.isEmpty {
                    emptyState
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.l)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                } else {
                    Section {
                        ForEach(shown) { item in
                            Button {
                                playback.jump(to: item.entry.id)
                            } label: {
                                HStack(spacing: Spacing.m) {
                                    TrackLabel(track: item.track, covers: session.covers)
                                    Image(systemName: "line.3.horizontal")
                                        .foregroundStyle(.tertiary)
                                        .accessibilityHidden(true)
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.clear)
                        }
                        .onDelete { offsets in
                            playback.removeFromQueue(Set(offsets.map { shown[$0].entry.id }))
                        }
                        .onMove { offsets, destination in
                            let following = shown.indices.contains(destination)
                                ? shown[destination].id : upcoming.first { $0.id == shown.last?.id }.flatMap { last in
                                    upcoming.drop { $0 != last }.dropFirst().first?.id
                                }
                            playback.moveInQueue(Set(offsets.map { shown[$0].id }), before: following)
                        }
                        if upcoming.count > Self.limit {
                            Text("and \((upcoming.count - Self.limit).formatted()) more")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .listRowBackground(Color.clear)
                        }
                    } header: {
                        sectionHeader("Up Next") {
                            Text(verbatim: summary(session.content.rows(for: upcoming.lazy.map(\.trackID)), total: upcoming.count))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    .listSectionSeparator(.hidden, edges: .top)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.top, Spacing.xs, for: .scrollContent)
            .navigationTitle("Up Next")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear", systemImage: "trash", role: .destructive) {
                        withAnimation(Motion.standard) { playback.clearUpcoming() }
                    }
                    .disabled(upcoming.isEmpty)
                    .help("Clear")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .tint(.primary)
            .animation(reduceMotion ? nil : Motion.standard, value: shown.map(\.id))
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if playback.isFindingSimilarSongs {
            ProgressView("Finding Similar Songs…")
                .tint(.secondary)
        } else {
            ContentUnavailableView(
                "No Upcoming Songs", systemImage: "music.note.list",
                description: Text(emptyNote)
            )
        }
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
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            Button("Stop") {
                withAnimation(Motion.standard) { playback.endEndlessMix() }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .accessibilityLabel("Stop Endless Mix")
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        sectionHeader(title) { EmptyView() }
    }

    private func sectionHeader(_ title: LocalizedStringKey, @ViewBuilder trailing: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Spacing.s)
            trailing()
        }
        .textCase(nil)
        .padding(.top, Spacing.s)
    }

    private func summary(_ tracks: [TrackRow], total: Int) -> String {
        let seconds = tracks.reduce(0) { $0 + $1.duration }
        return Formats.count(total, one: String(localized: "song"), many: String(localized: "songs"))
            + " · " + Formats.totalDuration(seconds: seconds)
    }

    private var emptyNote: String {
        switch playback.repeatMode {
        case .off: String(localized: "Playback ends after the current song.")
        case .all: String(localized: "After that, the queue starts over.")
        case .one: String(localized: "The current song repeats.")
        }
    }
}
#endif

