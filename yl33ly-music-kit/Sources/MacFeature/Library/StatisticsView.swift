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
            }
            .overlay { placeholder }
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
            if history.isRefreshing, history.status == .ready {
                ProgressView()
                    .controlSize(.small)
            }
            Picker("Period", selection: $period) {
                ForEach(ListeningPeriod.allCases) { period in
                    Text(verbatim: ListeningLabels.title(period)).tag(period)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
        .padding(.bottom, Spacing.s)
    }

    private var status: String {
        guard isReady, !history.stats.isEmpty else { return String(localized: "Statistics") }
        return [Formats.playCount(history.stats.plays), Formats.totalDuration(seconds: history.stats.seconds)]
            .joined(separator: ", ")
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ stats: ListeningStats) -> some View {
        ListeningHero(stats: stats, covers: session.covers, numberSize: ListeningHero.regularSize)
        ListeningFigures(stats: stats, columns: Self.figureColumns)
        ListeningTimelineCard(stats: stats)
        if !stats.artists.isEmpty {
            ListeningArtists(
                artists: stats.artists, artistCovers: session.content.artistCovers, covers: session.covers, side: Self.artistSide
            ) { pages.open(.artist($0.id)) }
        }
        LazyVGrid(columns: Self.columns, alignment: .leading, spacing: Spacing.l) {
            ListeningRanking(
                title: String(localized: "Top Songs"), leaders: stats.tracks, covers: session.covers, clicks: Self.playClicks
            ) { index in
                session.playback.play(trackIDs: stats.tracks.map(\.id), startAt: index)
            }
            ListeningRanking(title: String(localized: "Top Albums"), leaders: stats.albums, covers: session.covers) { index in
                pages.open(.album(stats.albums[index].id))
            }
            if !stats.genres.isEmpty {
                ListeningGenres(genres: stats.genres) { pages.open(.genre($0)) }
            }
            ListeningClock(stats: stats)
        }
    }

    private static let columns = [
        GridItem(.flexible(), spacing: Spacing.l, alignment: .top),
        GridItem(.flexible(), spacing: Spacing.l, alignment: .top),
    ]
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

    static let systemImage = "chart.bar.xaxis"
}
#endif
