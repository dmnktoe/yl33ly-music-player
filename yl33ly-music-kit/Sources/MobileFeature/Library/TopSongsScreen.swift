#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TopSongsScreen: View {
    let session: AppModel.Session
    let smartLists: SmartLists

    private var playback: Playback { session.playback }
    private var ids: [String] { smartLists.trackIDs[.mostPlayed] ?? [] }
    private var rows: [TrackRow] { session.content.rows(for: ids) }

    var body: some View {
        let rows = rows
        List {
            if !rows.isEmpty {
                Section {
                    hero(rows)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    let artists = PlayLeader.artists(of: rows)
                    if artists.count >= TopArtistsShelf.minimum {
                        TopArtistsShelf(
                            entries: artists.map { TopArtistsShelf.Entry(id: $0.id, name: $0.name, detail: playCount($0.plays)) },
                            session: session, margin: Self.margin
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                }
                .listSectionSeparator(.hidden)
                Section {
                    ForEach(rows.indices, id: \.self) { index in
                        let track = rows[index]
                        Button {
                            playback.play(trackIDs: rows.map(\.id), startAt: index)
                        } label: {
                            TopSongRow(
                                rank: index + 1, track: track, session: session,
                                isCurrent: playback.track?.id == track.id
                            )
                        }
                        .buttonStyle(PressStyle())
                        .trackActions(track, session: session)
                        .listRowInsets(EdgeInsets(top: 0, leading: Self.margin, bottom: 0, trailing: Self.margin))
                        .listRowBackground(Color.clear)
                    }
                }
                .listSectionSeparator(.hidden, edges: .top)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigationTitle(SmartList.mostPlayed.title)
        .navigationSubtitle(rows.isEmpty ? "" : summary(rows))
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if rows.isEmpty {
                ContentUnavailableView(
                    SmartList.mostPlayed.title, systemImage: SmartList.mostPlayed.systemImage,
                    description: Text(SmartList.mostPlayed.emptyDescription)
                )
            }
        }
    }

    // MARK: Hero

    private func summary(_ rows: [TrackRow]) -> String {
        [
            Formats.count(rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            playCount(rows.reduce(0) { $0 + $1.playCount })
        ].joined(separator: " · ")
    }

    private func playCount(_ count: Int) -> String {
        Formats.count(count, one: String(localized: "play"), many: String(localized: "plays"))
    }

    private func hero(_ rows: [TrackRow]) -> some View {
        let ids = rows.map(\.id)
        let isCurrent = playback.isPlaying(fromAnyOrderOf: ids)
        return VStack(spacing: Spacing.xl) {
            HStack(alignment: .bottom, spacing: Spacing.m) {
                if rows.count > 1 { leader(rows[1], rank: 2, ids: ids) }
                leader(rows[0], rank: 1, ids: ids)
                if rows.count > 2 { leader(rows[2], rank: 3, ids: ids) }
            }
            PlayShuffleButtons(
                emphasis: .tintedBackdrop(Palette.accent),
                isPlaying: isCurrent && playback.isPlaying,
                play: { if isCurrent { playback.togglePlayPause() } else { playback.playInOrder(ids) } },
                shuffle: { playback.playShuffled(ids) }
            )
            .frame(maxWidth: Self.buttonsMaxWidth)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Self.margin)
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.xl)
        .background(alignment: .top) {
            CoverGlow(coverIDs: rows.prefix(Self.leaderCount).map(\.coverArt), covers: session.covers, side: Self.glowSide)
        }
    }

    private func leader(_ track: TrackRow, rank: Int, ids: [String]) -> some View {
        let side = rank == 1 ? Self.firstSide : Self.otherSide
        let medal = rank == 1 ? Self.firstMedal : Self.otherMedal
        return Menu {
            TrackMenu(track: track, session: session)
        } label: {
            PodiumTile(
                rank: rank, title: track.title, detail: playCount(track.playCount), coverID: track.coverArt,
                covers: session.covers, side: side, medal: medal
            )
        } primaryAction: {
            playback.play(trackIDs: ids, startAt: rank - 1)
        }
        .menuStyle(.button)
        .buttonStyle(PressStyle())
        .podiumMedal(rank: rank, tile: side, medal: medal)
    }

    private static let margin: CGFloat = Spacing.l + Spacing.xs
    private static let buttonsMaxWidth: CGFloat = 520
    private static let leaderCount = 3
    private static let firstSide: CGFloat = 148
    private static let otherSide: CGFloat = 96
    private static let firstMedal: CGFloat = 44
    private static let otherMedal: CGFloat = 34
    private static let glowSide: CGFloat = 300
}

// MARK: - Rows

private struct TopSongRow: View {
    let rank: Int
    let track: TrackRow
    let session: AppModel.Session
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(.title3.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(rank == 1 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .frame(width: Self.rankWidth)
            CoverView(id: track.coverArt, size: .thumbnail, covers: session.covers)
                .frame(width: Self.coverSide, height: Self.coverSide)
                .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: track.title)
                    .font(.body.weight(isCurrent ? .semibold : .regular))
                    .foregroundStyle(isCurrent ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                Text(verbatim: track.artist)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            PlayCountBadge(count: track.playCount)
                .accessibilityLabel(Text(Formats.count(track.playCount, one: String(localized: "play"), many: String(localized: "plays"))))
            Menu {
                TrackMenu(track: track, session: session)
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: Self.menuSize, height: Self.menuSize)
                    .contentShape(.rect)
            }
            .menuIndicator(.hidden)
            .accessibilityLabel(Text("More"))
        }
        .padding(.vertical, Spacing.s)
        .contentShape(.rect)
    }

    private static let rankWidth: CGFloat = 36
    private static let coverSide: CGFloat = 48
    private static let menuSize: CGFloat = 32
}
#endif
