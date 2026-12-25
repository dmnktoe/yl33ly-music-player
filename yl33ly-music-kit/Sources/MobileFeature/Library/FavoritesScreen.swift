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
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(SettingsKey.mobileFavoritesOrder) private var storedOrder = Order.dateStarred.rawValue
    @AppStorage(SettingsKey.mobileFavoritesShowsArtists) private var showsArtists = true
    @State private var arrangement = FavoritesArrangement()
    @State private var isReady = false
    @State private var heroHeight = CGFloat.infinity
    @State private var isPastHero = false

    private struct Inputs: Equatable {
        var revision: Int
        var order: String
    }

    private var playback: Playback { session.playback }
    private var rows: [TrackRow] { arrangement.rows }
    private var order: Order { Order(rawValue: storedOrder) ?? .dateStarred }
    private var barScheme: ColorScheme { rows.isEmpty || isPastHero ? colorScheme : .dark }

    var body: some View {
        List {
            if !rows.isEmpty {
                Section {
                    hero
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    if showsArtists, arrangement.artists.count >= Self.minimumArtists {
                        TopArtistsShelf(
                            entries: arrangement.artists.map { artist in
                                TopArtistsShelf.Entry(
                                    id: artist.id, name: artist.name,
                                    detail: Formats.count(artist.count, one: String(localized: "song"), many: String(localized: "songs"))
                                )
                            },
                            session: session, margin: Self.margin
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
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
        .animation(Motion.standard, value: showsArtists)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top >= heroHeight
        } action: { _, isPast in
            isPastHero = isPast
        }
        .navigationTitle("Favorites")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(barScheme, for: .navigationBar)
        .background { NavigationBarFade(trigger: isPastHero) }
        .toolbar {
            if !rows.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Sort", systemImage: "line.3.horizontal.decrease") {
                        Picker("Sort By", selection: $storedOrder) {
                            ForEach(Order.allCases) { order in
                                Text(order.title).tag(order.rawValue)
                            }
                        }
                        if arrangement.artists.count >= Self.minimumArtists {
                            Toggle("Top Artists", systemImage: "person.2", isOn: $showsArtists)
                        }
                    }
                    .tint(isPastHero ? Palette.accent : .white)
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
        let cards = arrangement.leaders.map { row in
            FavoritesFan.Card(id: row.id, coverID: row.coverArt, label: "\(row.title), \(row.artist)")
        }
        return VStack(spacing: Spacing.xl) {
            FavoritesFan(
                cards: cards, covers: session.covers, side: sizeClass == .compact ? Self.fanSide : Self.fanSideRegular
            ) { index in
                guard let start = ids.firstIndex(of: cards[index].id) else { return }
                playback.play(trackIDs: ids, startAt: start)
            }
            FavoritesHeadline(summary: summary, count: rows.count, alignment: .center, showsEyebrow: false)
                .padding(.horizontal, Self.margin)
            PlayShuffleButtons(
                emphasis: .tinted(Palette.favorite),
                isPlaying: isCurrent && playback.isPlaying,
                play: { if isCurrent { playback.togglePlayPause() } else { playback.playInOrder(ids) } },
                shuffle: { playback.playShuffled(ids) }
            )
            .frame(maxWidth: Self.buttonsMaxWidth)
            .padding(.horizontal, Self.margin)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.xxl)
        .padding(.bottom, Spacing.xl)
        .background {
            VStack(spacing: 0) {
                Palette.favoritesNight.frame(height: Self.backdropReach)
                FavoritesBackdrop(glowCenter: .bottom, glowRadius: Self.glowRadius)
            }
            .padding(.top, -Self.backdropReach)
        }
        .environment(\.colorScheme, .dark)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heroHeight = $0 }
    }

    private static let glowRadius: CGFloat = 420
    private static let backdropReach: CGFloat = 600
    private static let margin: CGFloat = Spacing.l + Spacing.xs
    private static let buttonsMaxWidth: CGFloat = 520
    private static let minimumArtists = TopArtistsShelf.minimum
    private static let fanSide: CGFloat = 172
    private static let fanSideRegular: CGFloat = 196
}

// MARK: - Navigation Bar

private struct NavigationBarFade: UIViewRepresentable {
    let trigger: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(trigger: trigger)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        guard context.coordinator.trigger != trigger else { return }
        context.coordinator.trigger = trigger
        let controller = sequence(first: view as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first
        guard let bar = controller?.navigationController?.navigationBar else { return }
        let fade = CATransition()
        fade.type = .fade
        fade.duration = Self.duration
        bar.layer.add(fade, forKey: Self.key)
    }

    final class Coordinator {
        var trigger: Bool

        init(trigger: Bool) {
            self.trigger = trigger
        }
    }

    private static let duration = 0.35
    private static let key = "fade"
}
#endif
