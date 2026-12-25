#if os(iOS)
import DesignSystem
import RemoteLink
import yl33lyMusicCore
import SwiftUI
import Tokens

struct RemoteQueueScreen: View {
    let session: AppModel.Session
    let device: RemoteDevice

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var queue: RemoteQueue?

    private struct Revision: Equatable {
        let entryID: Int?
        let upcomingCount: Int
        let isShuffled: Bool
    }

    var body: some View {
        let player = device.player
        NavigationStack {
            List {
                if let current = queue?.current {
                    Section {
                        row(current.track, isCurrent: true)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    } header: {
                        sectionHeader("Now Playing")
                    }
                    .listSectionSeparator(.hidden)
                }
                if let queue, !queue.upcoming.isEmpty {
                    Section {
                        ForEach(queue.upcoming) { entry in
                            Button {
                                device.send(.jump(entryID: entry.id))
                            } label: {
                                row(entry.track, isCurrent: false)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.clear)
                        }
                        if queue.hiddenCount > 0 {
                            Text("and \(queue.hiddenCount.formatted()) more")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .listRowBackground(Color.clear)
                        }
                    } header: {
                        sectionHeader("Up Next")
                    }
                    .listSectionSeparator(.hidden, edges: .top)
                } else if queue != nil {
                    ContentUnavailableView("No Upcoming Songs", systemImage: "music.note.list")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.l)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.xl)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.top, Spacing.xs, for: .scrollContent)
            .navigationTitle(Text(verbatim: device.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .tint(.primary)
            .animation(reduceMotion ? nil : Motion.standard, value: queue?.upcoming.map(\.id))
        }
        .task(id: Revision(entryID: player.entryID, upcomingCount: player.upcomingCount, isShuffled: player.isShuffled)) {
            guard let loaded = await device.queue(), !Task.isCancelled else { return }
            queue = loaded
        }
    }

    @ViewBuilder
    private func row(_ track: RemoteTrack, isCurrent: Bool) -> some View {
        if let known = session.content.row(for: track.id) {
            TrackLabel(track: known, covers: session.covers, isCurrent: isCurrent) {
                if isCurrent {
                    LiveLevelIndicator(isAnimating: device.player.isPlaying)
                        .foregroundStyle(.secondary)
                        .frame(width: Self.levelSide, height: Self.levelSide)
                }
            }
        } else {
            HStack(spacing: Spacing.m) {
                CoverView(id: track.cover, size: .thumbnail, covers: session.covers)
                    .frame(width: CoverMetric.row, height: CoverMetric.row)
                    .clipShape(.rect(cornerRadius: Radius.thumbnail))
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: track.title)
                    Text(verbatim: track.artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                Spacer(minLength: Spacing.s)
            }
        }
    }

    private func sectionHeader(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.primary)
            .accessibilityAddTraits(.isHeader)
            .textCase(nil)
            .padding(.top, Spacing.s)
    }

    private static let levelSide: CGFloat = 14
}
#endif
