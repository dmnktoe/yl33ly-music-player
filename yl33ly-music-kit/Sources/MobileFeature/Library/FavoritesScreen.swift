#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesScreen: View {
    typealias Order = FavoritesArrangement.Order

    let session: AppModel.Session

    @AppStorage(SettingsKey.mobileFavoritesOrder) private var storedOrder = Order.dateStarred.rawValue
    @State private var arrangement = FavoritesArrangement()
    @State private var isReady = false
    @State private var filter = TrackFacetFilter()
    @State private var heroFrame = PlaylistHeroFrame()
    @AppStorage(SettingsKey.showsFavoriteFilters, store: AppProfile.defaults) private var showsFilters = true

    private struct Inputs: Equatable {
        var revision: Int
        var order: String
    }

    private var rows: [TrackRow] { arrangement.rows }
    private var shown: [TrackRow] { filter.selection == nil || !showsFilters ? rows : rows.filter { filter.includes($0) } }
    private var offersFilters: Bool { showsFilters && !filter.facets.all.isEmpty }
    private var order: Order { Order(rawValue: storedOrder) ?? .dateStarred }

    var body: some View {
        let shown = shown
        List {
            if !rows.isEmpty {
                Section {
                    hero(shown)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    if offersFilters {
                        TrackFacetBar(filter: filter)
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
                .listSectionSeparator(.hidden)
                Section {
                    TrackRows(rows: shown, session: session)
                        .listRowBackground(Color.clear)
                } footer: {
                    ListFooter(tracks: shown)
                }
                .listSectionSeparator(.hidden, edges: .bottom)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .playlistHeroBar(title: SmartList.favorites.title, hasHero: !rows.isEmpty, frame: $heroFrame)
        .toolbar {
            if !rows.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Sort", systemImage: "line.3.horizontal.decrease") {
                        Picker("Sort By", selection: $storedOrder) {
                            ForEach(Order.allCases) { order in
                                Text(order.title).tag(order.rawValue)
                            }
                        }
                    }
                }
            }
        }
        .onAppear {
            guard !isReady, session.content.isLoaded else { return }
            arrangement = FavoritesArrangement.make(session.content.tracks, order: order)
            isReady = true
        }
        .task(id: Inputs(revision: session.content.revision, order: storedOrder)) {
            let arranged = await FavoritesArrangement.arrange(session.content.tracks, order: order)
            guard !Task.isCancelled else { return }
            arrangement = arranged
            isReady = true
            await filter.update(arranged.rows, moodTags: session.moodTags)
        }
        .overlay {
            if !isReady {
                ProgressView()
            } else if rows.isEmpty {
                ContentUnavailableView(
                    SmartList.favorites.title, systemImage: "heart",
                    description: Text(SmartList.favorites.emptyDescription)
                )
                    .symbolDrawing()
            }
        }
    }

    // MARK: Hero

    private func summary(_ shown: [TrackRow]) -> String {
        [
            Formats.count(shown.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: filter.selection == nil || !showsFilters ? arrangement.duration : shown.reduce(0) { $0 + $1.duration })
        ].joined(separator: " · ")
    }

    private func hero(_ shown: [TrackRow]) -> some View {
        PlaylistHero(
            title: SmartList.favorites.title, details: summary(shown), coverIDs: PlaylistArtwork.coverIDs(of: rows),
            trackIDs: shown.map(\.id), session: session, frame: heroFrame, accent: Palette.favorite,
            bottomInset: offersFilters ? Spacing.s : Spacing.l
        )
    }
}
#endif
