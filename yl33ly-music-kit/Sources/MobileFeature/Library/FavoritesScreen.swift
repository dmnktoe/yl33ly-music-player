#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesScreen: View {
    typealias Order = FavoritesArrangement.Order

    let session: AppModel.Session

    @Environment(\.horizontalSizeClass) private var sizeClass
    @AppStorage(SettingsKey.mobileFavoritesOrder) private var storedOrder = Order.dateStarred.rawValue
    @State private var arrangement = FavoritesArrangement()
    @State private var isReady = false

    private struct Inputs: Equatable {
        var revision: Int
        var order: String
    }

    private var playback: Playback { session.playback }
    private var rows: [TrackRow] { arrangement.rows }
    private var order: Order { Order(rawValue: storedOrder) ?? .dateStarred }

    var body: some View {
        List {
            if !rows.isEmpty {
                Section {
                    hero
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listSectionSeparator(.hidden)
                Section {
                    TrackRows(rows: rows, session: session)
                        .listRowBackground(Color.clear)
                } footer: {
                    ListFooter(tracks: rows)
                }
                .listSectionSeparator(.hidden, edges: .bottom)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigationTitle("Favorites")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !rows.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Sort", systemImage: "arrow.up.arrow.down") {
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
        }
        .overlay {
            if !isReady {
                ProgressView()
            } else if rows.isEmpty {
                ContentUnavailableView(
                    SmartList.favorites.title, systemImage: "heart",
                    description: Text(SmartList.favorites.emptyDescription)
                )
            }
        }
    }

    // MARK: Hero

    private var summary: String {
        [
            Formats.count(rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: arrangement.duration)
        ].joined(separator: " · ")
    }

    private var hero: some View {
        let ids = rows.map(\.id)
        let isCurrent = playback.isPlaying(fromAnyOrderOf: ids)
        return SmartListHero(tint: Palette.favorite, buttonTint: Palette.favorite, ids: ids, playback: playback) {
            if let song = arrangement.cover {
                Button {
                    playback.play(trackIDs: ids, startAt: ids.firstIndex(of: song.id) ?? 0)
                } label: {
                    CoverCascade(
                        coverIDs: Array(arrangement.coverIDs.prefix(Self.coverCount)), covers: session.covers,
                        side: sizeClass == .compact ? Self.coverSide : Self.coverSideRegular,
                        isSpread: isCurrent && playback.isPlaying
                    )
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(Text(verbatim: "\(song.title), \(song.artist)"))
            }
            DetailHeadline(title: String(localized: "Songs You Love")) {
                Text(verbatim: summary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
            }
        }
    }

    private static let coverCount = 5
    private static let coverSide: CGFloat = 168
    private static let coverSideRegular: CGFloat = 240
}
#endif
