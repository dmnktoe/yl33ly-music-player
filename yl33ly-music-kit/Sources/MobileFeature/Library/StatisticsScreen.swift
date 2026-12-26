#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct StatisticsScreen: View {
    let session: AppModel.Session

    @AppStorage(SettingsKey.statisticsPeriod, store: AppProfile.defaults) private var period = ListeningPeriod.month
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(Navigator.self) private var navigator: Navigator?

    private var history: ListeningHistory { session.listening }
    private var isReady: Bool { history.status == .ready && session.content.isLoaded }
    private var isWide: Bool { sizeClass == .regular }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Picker("Period", selection: $period) {
                    ForEach(ListeningPeriod.allCases) { period in
                        Text(verbatim: ListeningLabels.title(period)).tag(period)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                if isReady, !history.stats.isEmpty {
                    content(history.stats)
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.s)
            .padding(.bottom, Spacing.xl)
            .animation(Motion.standard, value: history.stats)
        }
        .navigationTitle("Statistics")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await history.refresh(force: true) }
        .overlay { placeholder }
        .task(id: Inputs(period: period, revision: session.content.revision)) { await history.show(period) }
        .task { await history.refresh() }
    }

    private struct Inputs: Hashable {
        let period: ListeningPeriod
        let revision: Int
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ stats: ListeningStats) -> some View {
        ListeningHero(
            stats: stats, covers: session.covers,
            textSize: isWide ? ListeningHero.regularSize : ListeningHero.compactSize
        ) {
            navigator?.show(.artist(key: $0.id, name: $0.name))
        } playTrack: { track in
            session.playback.play(
                trackIDs: stats.tracks.map(\.id), startAt: stats.tracks.firstIndex { $0.id == track.id } ?? 0
            )
        }
        ListeningFigures(stats: stats, columns: isWide ? Self.wideFigureColumns : Self.figureColumns)
        ListeningTimelineCard(stats: stats)
        if !stats.artists.isEmpty {
            ListeningArtists(
                artists: stats.artists, artistCovers: session.content.artistCovers, covers: session.covers, side: Self.artistSide
            ) { navigator?.show(.artist(key: $0.id, name: $0.name)) }
        }
        ListeningRanking(title: String(localized: "Top Songs"), leaders: stats.tracks, covers: session.covers) { index in
            session.playback.play(trackIDs: stats.tracks.map(\.id), startAt: index)
        }
        ListeningRanking(title: String(localized: "Top Albums"), leaders: stats.albums, covers: session.covers) { index in
            navigator?.show(.album(stats.albums[index].id))
        }
        if !stats.genres.isEmpty {
            ListeningGenres(genres: stats.genres) { navigator?.show(.genre($0)) }
        }
        ListeningClock(stats: stats, hoursPerCell: isWide ? 1 : Self.hoursPerCell)
    }

    private static let hoursPerCell = 2
    private static let figureColumns = 2
    private static let wideFigureColumns = 4
    private static let artistSide: CGFloat = 84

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
