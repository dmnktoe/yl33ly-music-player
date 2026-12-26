#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct StatisticsView: View {
    let session: AppModel.Session
    let pages: LibraryPageStack

    @AppStorage(SettingsKey.statisticsPeriod, store: AppProfile.defaults) private var period = ListeningPeriod.month
    @State private var contentWidth: CGFloat?

    private var history: ListeningHistory { session.listening }
    private var isReady: Bool { history.status == .ready && session.content.isLoaded }

    var body: some View {
        VStack(spacing: 0) {
            LibraryScrollView {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    header
                    if isReady, !history.stats.isEmpty {
                        content(history.stats)
                    }
                }
                .padding(PageHeadline.pageInset)
                .animation(Motion.standard, value: history.stats)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
            }
            .overlay { placeholder }
            .overlay(alignment: .topLeading) {
                HStack(spacing: Spacing.m) {
                    if history.isRefreshing, history.status == .ready {
                        ProgressView()
                            .controlSize(.small)
                    }
                    periodPicker
                }
                .padding(PageHeadline.pageInset)
                .frame(width: contentWidth, alignment: .trailing)
            }
            StatusBar(text: status)
        }
        .task(id: Inputs(period: period, revision: session.content.revision)) { await history.show(period) }
        .task { await history.refresh() }
    }

    private struct Inputs: Hashable {
        let period: ListeningPeriod
        let revision: Int
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: Spacing.m) {
            PageHeadline(title: String(localized: "Statistics"))
        }
        .padding(.bottom, Spacing.s)
    }

    private var periodPicker: some View {
        Picker("Period", selection: $period) {
            ForEach(ListeningPeriod.allCases) { period in
                Text(verbatim: ListeningLabels.title(period)).tag(period)
            }
        }
        .pickerStyle(.tabs)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .labelsHidden()
        .fixedSize()
        .glassEffect(in: .capsule)
    }

    private var status: String {
        guard isReady, !history.stats.isEmpty else { return String(localized: "Statistics") }
        return [Formats.playCount(history.stats.plays), Formats.totalDuration(seconds: history.stats.seconds)]
            .joined(separator: ", ")
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ stats: ListeningStats) -> some View {
        ListeningHero(stats: stats, covers: session.covers, textSize: ListeningHero.regularSize) {
            pages.open(.artist($0.id))
        } playTrack: { track in
            session.playback.play(
                trackIDs: stats.tracks.map(\.id), startAt: stats.tracks.firstIndex { $0.id == track.id } ?? 0
            )
        }
        ListeningFigures(stats: stats, columns: Self.figureColumns)
        ListeningTimelineCard(stats: stats)
        if !stats.artists.isEmpty {
            ListeningArtists(
                artists: stats.artists, artistCovers: session.content.artistCovers, covers: session.covers, side: Self.artistSide
            ) { pages.open(.artist($0.id)) }
        }
        pair {
            ListeningRanking(
                title: String(localized: "Top Songs"), leaders: stats.tracks, covers: session.covers, clicks: Self.playClicks,
                openArtist: openArtist
            ) { index in
                session.playback.play(trackIDs: stats.tracks.map(\.id), startAt: index)
            }
            ListeningRanking(
                title: String(localized: "Top Albums"), leaders: stats.albums, covers: session.covers, openArtist: openArtist
            ) { index in
                pages.open(.album(stats.albums[index].id))
            }
        }
        pair {
            if !stats.genres.isEmpty {
                ListeningGenres(genres: stats.genres) { pages.open(.genre($0)) }
            }
            ListeningClock(stats: stats)
        }
    }

    private func openArtist(_ artist: ArtistCredit) {
        pages.open(.artist(artist.key))
    }

    private func pair(@ViewBuilder _ cards: () -> some View) -> some View {
        HStack(alignment: .top, spacing: Spacing.l) {
            cards()
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private static let figureColumns = 4
    private static let artistSide: CGFloat = 96
    private static let playClicks = 2

    // MARK: - Placeholder

    @ViewBuilder
    private var placeholder: some View {
        switch history.status {
        case .idle, .loading:
            ProgressView()
        case .unsupported:
            ContentUnavailableView {
                Label("Statistics Unavailable", systemImage: Self.systemImage)
            } description: {
                Text("Statistics need Navidrome 0.64 or later and an account that signs in with a password.")
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("Statistics Unavailable", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    Task { await history.refresh() }
                }
            }
        case .ready:
            if !isReady {
                ProgressView()
            } else if history.stats.isEmpty {
                ContentUnavailableView {
                    Label("Nothing Played Yet", systemImage: Self.systemImage)
                } description: {
                    Text("What you play in this period shows up here.")
                }
            }
        }
    }

    static let systemImage = LibrarySection.statistics.systemImage
}
#endif
