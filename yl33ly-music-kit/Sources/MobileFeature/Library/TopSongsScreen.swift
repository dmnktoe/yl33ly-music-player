#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TopSongsScreen: View {
    let session: AppModel.Session
    let smartLists: SmartLists

    @State private var ranking = PlayRanking.songs
    @State private var heroFrame = PlaylistHeroFrame()
    @AppStorage(SettingsKey.showsPodium, store: AppProfile.defaults) private var showsPodium = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(Navigator.self) private var navigator: Navigator?

    private var playback: Playback { session.playback }
    private var ids: [String] { smartLists.trackIDs[.mostPlayed] ?? [] }
    private var rows: [TrackRow] { session.content.rows(for: ids) }

    var body: some View {
        let rows = rows
        let artists = PlayLeader.artists(of: rows)
        let offersArtists = artists.count >= PlayRanking.minimumArtists
        List {
            if !rows.isEmpty {
                Section {
                    hero(rows)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    if showsPodium {
                        podium(rows)
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                    if offersArtists {
                        rankingPicker
                            .listRowInsets(EdgeInsets(
                                top: 0, leading: PlaylistHeroMetrics.margin, bottom: 0, trailing: PlaylistHeroMetrics.margin
                            ))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
                .listSectionSeparator(.hidden)
                Section {
                    if offersArtists, ranking == .artists {
                        artistRows(artists)
                    } else {
                        songRows(rows)
                    }
                }
                .listSectionSeparator(.hidden, edges: .top)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .playlistHeroBar(title: SmartList.mostPlayed.title, hasHero: !rows.isEmpty, frame: $heroFrame)
        .overlay {
            if rows.isEmpty {
                ContentUnavailableView(
                    SmartList.mostPlayed.title, systemImage: SmartList.mostPlayed.systemImage,
                    description: Text(SmartList.mostPlayed.emptyDescription)
                )
                    .symbolDrawing()
            }
        }
    }

    // MARK: Ranking

    private var rankingPicker: some View {
        Picker("Most Played", selection: $ranking) {
            Text("Top Songs").tag(PlayRanking.songs)
            Text("Top Artists").tag(PlayRanking.artists)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private func songRows(_ rows: [TrackRow]) -> some View {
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
            .listRowInsets(EdgeInsets(top: 0, leading: PlaylistHeroMetrics.margin, bottom: 0, trailing: PlaylistHeroMetrics.margin))
            .listRowBackground(Color.clear)
        }
    }

    private func artistRows(_ artists: [PlayLeader]) -> some View {
        ForEach(Array(artists.enumerated()), id: \.element.id) { index, artist in
            Button {
                navigator?.show(.artist(key: artist.id, name: artist.name))
            } label: {
                HStack(spacing: Spacing.m) {
                    RankedArtistRow(
                        rank: index + 1, name: artist.name.isEmpty ? String(localized: "Unknown Artist") : artist.name,
                        plays: artist.plays, coverID: session.content.artistCovers.coverArt(artistKey: artist.id),
                        covers: session.covers
                    )
                    MoreMenu { TopArtistMenu(artist: artist, session: session) }
                }
                .padding(.vertical, Spacing.s)
            }
            .buttonStyle(PressStyle())
            .contextMenu { TopArtistMenu(artist: artist, session: session) }
            .listRowInsets(EdgeInsets(top: 0, leading: PlaylistHeroMetrics.margin, bottom: 0, trailing: PlaylistHeroMetrics.margin))
            .listRowBackground(Color.clear)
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
        PlaylistHero(
            title: SmartList.mostPlayed.title, details: summary(rows), coverIDs: PlaylistArtwork.coverIDs(of: rows),
            trackIDs: rows.map(\.id), session: session, frame: heroFrame
        )
    }

    private func podium(_ rows: [TrackRow]) -> some View {
        let ids = rows.map(\.id)
        return HStack(alignment: .bottom, spacing: Spacing.m) {
            if rows.count > 1 { leader(rows[1], rank: 2, ids: ids) }
            leader(rows[0], rank: 1, ids: ids)
            if rows.count > 2 { leader(rows[2], rank: 3, ids: ids) }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.l)
    }

    private func leader(_ track: TrackRow, rank: Int, ids: [String]) -> some View {
        let isCompact = sizeClass == .compact
        let side = switch rank {
        case 1: isCompact ? Self.firstSide : Self.firstSideRegular
        default: isCompact ? Self.otherSide : Self.otherSideRegular
        }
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

    private static let firstSide: CGFloat = 132
    private static let otherSide: CGFloat = 96
    private static let firstSideRegular: CGFloat = 204
    private static let otherSideRegular: CGFloat = 136
    private static let firstMedal: CGFloat = 44
    private static let otherMedal: CGFloat = 34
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
            MoreMenu { TrackMenu(track: track, session: session) }
        }
        .padding(.vertical, Spacing.s)
        .contentShape(.rect)
    }

    private static let rankWidth: CGFloat = 36
    private static let coverSide: CGFloat = 48
}

private struct MoreMenu<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        Menu {
            content
        } label: {
            Image(systemName: "ellipsis")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tertiary)
                .frame(width: side, height: side)
                .contentShape(.rect)
        }
        .menuIndicator(.hidden)
        .accessibilityLabel(Text("More"))
    }

    private var side: CGFloat { 32 }
}

private struct TopArtistMenu: View {
    let artist: PlayLeader
    let session: AppModel.Session

    var body: some View {
        Button("Play", systemImage: "play") { session.playback.playInOrder(trackIDs) }
        Button("Shuffle", systemImage: "shuffle") { session.playback.playShuffled(trackIDs) }
        Divider()
        Button("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward") {
            session.playback.playNext(trackIDs)
        }
        Button("Play Last", systemImage: "text.line.last.and.arrowtriangle.forward") {
            session.playback.enqueue(trackIDs)
        }
        Button("Start Endless Mix", systemImage: "infinity") {
            session.startEndlessMix(artistKey: artist.id, name: artist.name)
        }
    }

    private var trackIDs: [String] {
        TrackFilter(artistKey: artist.id).apply(to: session.content.tracks).sorted(using: TrackSort(.album)).map(\.id)
    }
}
#endif
