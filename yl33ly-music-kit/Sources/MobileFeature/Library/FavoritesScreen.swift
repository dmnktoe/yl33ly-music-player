#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesScreen: View {
    typealias Order = FavoritesArrangement.Order

    let session: AppModel.Session

    @Environment(Navigator.self) private var navigator: Navigator?
    @AppStorage("mobileFavoritesOrder") private var storedOrder = Order.dateStarred.rawValue
    @AppStorage("mobileFavoritesShowsArtists") private var showsArtists = true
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
                    if showsArtists, arrangement.artists.count >= Self.minimumArtists {
                        artistShelf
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
        .navigationTitle("Favorites")
        .navigationSubtitle(rows.isEmpty ? "" : summary)
        .navigationBarTitleDisplayMode(.inline)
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
        return VStack(spacing: Spacing.xl) {
            FavoritesFan(coverIDs: arrangement.coverIDs, covers: session.covers)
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
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.xl)
        .background(alignment: .bottom) {
            LinearGradient(
                stops: [
                    .init(color: Palette.favorite.opacity(Self.glow), location: Self.glowFadeStart),
                    .init(color: Palette.favorite.opacity(0), location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: Self.glowHeight)
            .accessibilityHidden(true)
        }
    }

    // MARK: Artists

    private var artistShelf: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Top Artists")
                .font(.title3.weight(.semibold))
                .tracking(-0.3)
                .padding(.horizontal, Self.margin)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.m) {
                    ForEach(arrangement.artists) { artist in
                        Button {
                            navigator?.show(.artist(key: artist.id, name: artist.name))
                        } label: {
                            ArtistChip(
                                name: artist.name.isEmpty ? String(localized: "Unknown Artist") : artist.name,
                                detail: Formats.count(artist.count, one: String(localized: "song"), many: String(localized: "songs")),
                                coverID: session.content.artistCovers.coverArt(artistKey: artist.id),
                                covers: session.covers
                            )
                        }
                        .buttonStyle(PressStyle())
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Self.margin, for: .scrollContent)
            .scrollClipDisabled()
        }
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.l)
    }

    private static let glow = 0.35
    private static let glowHeight: CGFloat = 1200
    private static let glowFadeStart = 0.5
    private static let margin: CGFloat = Spacing.l + Spacing.xs
    private static let buttonsMaxWidth: CGFloat = 520
    private static let minimumArtists = 3
}

private struct ArtistChip: View {
    let name: String
    let detail: String
    let coverID: String?
    let covers: CoverArtCache

    var body: some View {
        VStack(spacing: Spacing.s) {
            ArtistImage(id: coverID, size: .grid, covers: covers)
                .frame(width: Self.imageSize, height: Self.imageSize)
                .elevation(.tile)
            VStack(spacing: 1) {
                Text(name)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
        .frame(width: Self.imageSize + Spacing.m)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private static let imageSize: CGFloat = 84
}

private struct FavoritesFan: View {
    let coverIDs: [String]
    let covers: CoverArtCache

    var body: some View {
        ZStack {
            ForEach(Array(coverIDs.prefix(Self.limit).enumerated()), id: \.element) { index, id in
                let depth = CGFloat((index + 1) / 2)
                let direction: CGFloat = index.isMultiple(of: 2) ? 1 : -1
                CoverView(id: id, size: .large, covers: covers)
                    .frame(width: Self.side, height: Self.side)
                    .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
                            .strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline)
                    }
                    .elevation(index == 0 ? .artwork : .tile)
                    .scaleEffect(1 - depth * Self.scaleStep)
                    .rotationEffect(.degrees(depth * direction * Self.tilt), anchor: .bottom)
                    .offset(x: depth * direction * Self.spread)
                    .zIndex(-depth)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.side)
        .accessibilityHidden(true)
    }

    private static let limit = 5
    private static let side: CGFloat = 196
    private static let spread: CGFloat = 62
    private static let scaleStep: CGFloat = 0.14
    private static let tilt: Double = 5
    private static let edgeOpacity = 0.14
}
#endif
