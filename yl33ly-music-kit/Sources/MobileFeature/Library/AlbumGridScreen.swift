#if os(iOS)
import DesignSystem
import LibraryStore
import NavidromeKit
import yl33lyMusicCore
import SwiftUI
import Tokens

struct AlbumGridScreen: View {
    nonisolated enum Scope: Hashable, Sendable {
        case all
        case compilations
        case artist(String)
        case genre(String)

        var artistKey: String? {
            if case .artist(let key) = self { key } else { nil }
        }

        var genre: String? {
            if case .genre(let name) = self { name } else { nil }
        }
    }

    nonisolated enum Order: String, CaseIterable, Identifiable, Sendable {
        case artist, name, year, dateAdded

        var id: String { rawValue }

        nonisolated func letterKey(_ album: AlbumRow) -> String? {
            switch self {
            case .artist: album.artistSort
            case .name: album.sortName
            case .year, .dateAdded: nil
            }
        }

        var title: String {
            switch self {
            case .artist: String(localized: "Artist")
            case .name: String(localized: "Album Name")
            case .year: String(localized: "Year")
            case .dateAdded: String(localized: "Recently Added")
            }
        }
    }

    let session: AppModel.Session
    let title: String
    let scope: Scope

    @Environment(\.horizontalSizeClass) private var sizeClass
    @AppStorage(SettingsKey.mobileAlbumColumns) private var compactColumns = GridColumns.automatic
    @AppStorage(SettingsKey.mobileAlbumColumnsRegular) private var regularColumns = GridColumns.automatic
    @AppStorage(SettingsKey.mobileAlbumOrder) private var storedOrder = Order.artist.rawValue
    @AppStorage(SettingsKey.mobileAlbumLayout) private var layout = CollectionLayout.grid
    @State private var albums: [AlbumRow] = []
    @State private var guests: [TrackRow] = []
    @State private var sections: [LetterSection<AlbumRow>] = []
    @State private var isPastHero = false
    @State private var viewport = CGSize.zero
    @State private var biography: String?
    @State private var info: ArtistInfo?
    @State private var related = RelatedArtists()
    @AppStorage(SettingsKey.usesListenBrainz, store: AppProfile.defaults) private var usesListenBrainz = false
    @State private var showsBiography = false
    @State private var isReady = false
    @State private var query = ""
    @State private var mosaic: [String]?
    @State private var genreTracks = GenreTracks()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(SettingsKey.mobileStillArtwork, store: AppProfile.defaults) private var holdsStill = false

    @AppStorage(SettingsKey.headerCoverColors, store: AppProfile.defaults) private var showsHeaderCovers = true

    private nonisolated struct GenreTracks: Sendable {
        var ids: [String] = []
        var duration = 0
    }

    private struct RelatedInputs: Equatable {
        var isLoaded: Bool
        var usesListenBrainz: Bool
    }

    private struct Inputs: Equatable {
        var revision: Int
        var order: String
        var query: String
    }

    private var order: Order { Order(rawValue: storedOrder) ?? .artist }
    private var playback: Playback { session.playback }

    private static let adaptiveColumns = [
        GridItem(.adaptive(minimum: CoverMetric.tileMinimum, maximum: CoverMetric.tileMaximum), spacing: Spacing.l, alignment: .top)
    ]

    private var columns: [GridItem] {
        let count = sizeClass == .regular ? regularColumns : compactColumns
        guard count > GridColumns.automatic else { return Self.adaptiveColumns }
        return GridColumns.items(count, spacing: count > 2 ? Spacing.m : Spacing.l)
    }

    var body: some View {
        ScrollViewReader { proxy in
            grid
                .overlay(alignment: .trailing) {
                    if sections.count > 1 {
                        LetterScrubber(letters: sections.map(\.letter)) { letter in
                            proxy.scrollTo(letter, anchor: .top)
                        }
                        .padding(.trailing, Spacing.xxs)
                    }
                }
        }
        .librarySearch($query, prompt: searchPrompt)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(scope.artistKey == nil && scope.genre == nil ? .automatic : .inline)
        .toolbar {
            if hasHero {
                ToolbarItem(placement: .principal) {
                    HeroBarTitle(title: title, isShown: isPastHero)
                }
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if let key = scope.artistKey {
                    artistMenu(key: key)
                } else {
                    if searchPrompt != nil {
                        ShuffleToolbarButton(playback: playback, trackIDs: scopeTrackIDs)
                            .disabled(albums.isEmpty)
                    }
                    LayoutButton(layout: $layout)
                    SortMenu(selection: $storedOrder, options: Order.self)
                }
            }
        }
        .task(id: Inputs(revision: session.content.revision, order: storedOrder, query: query)) {
            let arranged = await Self.arrange(session.content.albums, scope: scope, order: order, query: query)
            guard !Task.isCancelled else { return }
            albums = arranged.albums
            sections = arranged.sections
            if let key = scope.artistKey {
                guests = await Self.guests(of: key, albums: session.content.albums, tracks: session.content.tracks)
                mosaic = await Self.mosaic(of: key, name: title, albums: session.content.albums)
            }
            if let genre = scope.genre {
                genreTracks = await Self.tracks(of: genre, in: session.content.tracks)
            }
            isReady = true
        }
        .overlay {
            if isReady, albums.isEmpty, guests.isEmpty {
                if scope == .compilations {
                    LibraryEmptyState(
                        query: query, title: "No Compilations", systemImage: "person.2.crop.square.stack",
                        description: "Albums marked as compilations appear here."
                    )
                } else {
                    LibraryEmptyState(query: query, title: "No Albums", systemImage: "square.stack")
                }
            }
        }
    }

    private var searchPrompt: LocalizedStringKey? {
        switch scope {
        case .all: "Search Albums"
        case .compilations: "Search Compilations"
        case .artist, .genre: nil
        }
    }

    private var heroCoverID: String? {
        scope.artistKey.flatMap { session.content.artistCovers.coverArt(artistKey: $0) }
    }

    private var hasHero: Bool { heroCoverID != nil || showsGenreHero }
    private var genreHeroHeight: CGFloat { showsHeaderCovers ? GenreHero.height : GenreHero.plainHeight }
    private var showsGenreHero: Bool { scope.genre != nil && (!isReady || !albums.isEmpty) }

    private var grid: some View {
        ScrollView {
            if showsGenreHero {
                genreHero
            }
            if let coverID = heroCoverID {
                artistHero(coverID: coverID)
            } else if let key = scope.artistKey {
                artistHeader(key: key)
            }
            if scope.artistKey != nil, !albums.isEmpty || !guests.isEmpty {
                PlayShuffleButtons(
                    emphasis: .neutral,
                    play: { playback.playInOrder(scopeTrackIDs()) },
                    shuffle: { playback.playShuffled(scopeTrackIDs()) }
                )
                .frame(maxWidth: Self.buttonsMaxWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.l)
                .padding(.bottom, Spacing.l)
            }
            Group {
                switch layout {
                case .grid:
                    LazyVGrid(columns: columns, spacing: Spacing.xl) {
                        ForEach(albums) { album in
                            tile(album)
                                .id(anchors[album.id] ?? album.id)
                        }
                    }
                case .list:
                    LazyVStack(spacing: 0) {
                        ForEach(albums) { album in
                            row(album)
                                .id(anchors[album.id] ?? album.id)
                        }
                    }
                }
            }
            .transition(.opacity)
            .padding(.leading, Spacing.l)
            .padding(.trailing, sections.count > 1 ? Spacing.l + LetterScrubber.width : Spacing.l)
            .padding(.bottom, Spacing.xl)
            if !guests.isEmpty {
                appearances
            }
            if !related.isEmpty {
                similarArtists
            }
        }
        .ignoresSafeArea(.container, edges: heroCoverID == nil ? [] : .top)
        .scrollEdgeEffectHidden(hasHero && !isPastHero, for: .top)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top > (showsGenreHero ? genreHeroHeight : heroHeight) * Self.heroTitleThreshold
        } action: { _, isPast in
            isPastHero = isPast
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { viewport = $0 }
        .task(id: scope.artistKey) {
            guard let id = scope.artistKey.flatMap(ArtistKey.serverID) else { return }
            guard let loaded = try? await session.client.artistInfo(id: id), !Task.isCancelled else { return }
            biography = loaded.plainBiography
            info = loaded
        }
        .task(id: RelatedInputs(isLoaded: info != nil, usesListenBrainz: usesListenBrainz)) {
            guard let info else { return }
            let own = session.artistSuggestions.related(from: info)
            related = own
            guard usesListenBrainz, let id = info.musicBrainzID else { return }
            let extended = await session.artistSuggestions.extend(own, artistID: id, name: displayName)
            guard !Task.isCancelled else { return }
            withAnimation(Motion.standard) { related = extended }
        }
        .sheet(isPresented: $showsBiography) {
            BiographySheet(name: displayName, text: biography ?? "")
        }
    }

    private var displayName: String {
        title.isEmpty ? String(localized: "Unknown Artist") : title
    }

    private var heroHeight: CGFloat {
        guard viewport.width > 0 else { return Self.heroFallbackHeight }
        return min(viewport.width, viewport.height * Self.heroHeightShare)
    }

    private func artistMenu(key: String) -> some View {
        Menu("More", systemImage: "ellipsis") {
            Section {
                Button("Start Endless Mix", systemImage: "infinity") {
                    session.startEndlessMix(artistKey: key, name: displayName)
                }
                .disabled(albums.isEmpty && guests.isEmpty)
            }
            Section {
                LayoutButton(layout: $layout)
                SortPicker(selection: $storedOrder, options: Order.self)
                    .pickerStyle(.menu)
            }
        }
        .tint(heroCoverID == nil ? nil : Color.primary)
    }

    private var genreHero: some View {
        let tint = GenreStyle(genre: title).tint
        return VStack(alignment: .leading, spacing: Spacing.l) {
            GenreHero(
                genre: title, details: isReady ? genreDetails : " ",
                isStill: reduceMotion || holdsStill || isPastHero, showsStage: showsHeaderCovers
            )
            TrackListPlayButtons(
                playback: playback, trackIDs: genreTracks.ids, emphasis: .tinted(showsHeaderCovers ? tint : .primary)
            )
            .disabled(genreTracks.ids.isEmpty)
            .frame(maxWidth: Self.buttonsMaxWidth)
            .padding(.horizontal, Spacing.l)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Spacing.xl)
    }

    private var genreDetails: String {
        let count = albums.count
        return [
            count == 1 ? String(localized: "1 album") : String(localized: "\(count.formatted()) albums"),
            Formats.count(genreTracks.ids.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: genreTracks.duration)
        ].joined(separator: " · ")
    }

    @concurrent
    private nonisolated static func tracks(of genre: String, in tracks: [TrackRow]) async -> GenreTracks {
        let rows = TrackFilter(genre: genre).apply(to: tracks).sorted(using: TrackSort(.album))
        return GenreTracks(ids: rows.map(\.id), duration: rows.reduce(0) { $0 + $1.duration })
    }

    private func artistHero(coverID: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: heroHeight)
                .overlay {
                    heroArtwork(coverID: coverID)
                        .aspectRatio(contentMode: .fill)
                        .mask {
                            LinearGradient(
                                stops: [
                                    .init(color: .black, location: 0),
                                    .init(color: .black, location: 0.5),
                                    .init(color: .black.opacity(0.35), location: 0.78),
                                    .init(color: .clear, location: 1)
                                ],
                                startPoint: .top, endPoint: .bottom
                            )
                        }
                        .visualEffect { content, proxy in
                            let y = proxy.frame(in: .scrollView(axis: .vertical)).minY
                            let height = max(proxy.size.height, 1)
                            return content
                                .scaleEffect(y > 0 ? (height + y) / height : 1, anchor: .top)
                                .offset(y: y > 0 ? -y : -y * Self.heroParallax)
                        }
                        .ignoresSafeArea(.container, edges: .horizontal)
                }
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(displayName)
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.6)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                if let biography {
                    Button {
                        showsBiography = true
                    } label: {
                        Text(biography)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(Self.biographyLines)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: Self.biographyMaxWidth, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows the whole biography")
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, -Self.titleOverlap)
            .padding(.bottom, biography == nil ? -Spacing.xs : Spacing.l)
        }
        .animation(Motion.standard, value: biography)
    }

    @ViewBuilder
    private func heroArtwork(coverID: String) -> some View {
        if let mosaic {
            CompilationMosaic(coverIDs: mosaic, covers: session.covers)
        } else if let key = scope.artistKey, !isReady, Discography.isVariousArtists(key: key, name: title) {
            CompilationMosaic(coverIDs: [], covers: session.covers)
        } else {
            CoverView(id: coverID, size: .large, covers: session.covers)
        }
    }

    @concurrent
    private nonisolated static func mosaic(of key: String, name: String, albums: [AlbumRow]) async -> [String]? {
        guard Discography.isCompilationArtist(key: key, name: name, albums: albums) else { return nil }
        return Discography.compilationCovers(of: key, albums: albums)
    }

    private static let titleOverlap: CGFloat = 52
    private static let heroHeightShare: CGFloat = 0.62
    private static let heroFallbackHeight: CGFloat = 360
    private static let heroParallax: CGFloat = 0.45
    private static let heroTitleThreshold: CGFloat = 0.75
    private static let biographyLines = 3
    private static let biographyMaxWidth: CGFloat = 560
    private static let buttonsMaxWidth: CGFloat = 520

    private func artistHeader(key: String) -> some View {
        VStack(spacing: Spacing.m) {
            ArtistImage(id: session.content.artistCovers.coverArt(artistKey: key), size: .large, covers: session.covers)
                .frame(width: CoverMetric.portrait, height: CoverMetric.portrait)
            Text(title.isEmpty ? String(localized: "Unknown Artist") : title)
                .font(.title2.weight(.semibold))
                .tracking(-0.4)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.xxl)
        .padding(.top, Spacing.s)
        .padding(.bottom, Spacing.l)
    }

    private var appearances: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Appears On")
                .font(.title3.weight(.semibold))
                .tracking(-0.3)
                .accessibilityAddTraits(.isHeader)
            LazyVStack(spacing: Spacing.s) {
                TrackRows(rows: guests, session: session)
            }
        }
        .padding(.horizontal, Spacing.l)
        .padding(.bottom, Spacing.xl)
    }

    private var similarArtists: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Similar Artists")
                .font(.title3.weight(.semibold))
                .tracking(-0.3)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Spacing.l)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Spacing.l) {
                    ForEach(related.known) { artist in
                        NavigationLink(value: MobileRoute.artist(key: artist.id, name: artist.name)) {
                            VStack(spacing: Spacing.s) {
                                ArtistImage(
                                    id: session.content.artistCovers.coverArt(artistKey: artist.id),
                                    size: .grid, covers: session.covers
                                )
                                Text(verbatim: artist.name)
                                    .font(.callout.weight(.medium))
                                    .lineLimit(1)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(PressStyle())
                        .frame(width: Self.similarSide)
                    }
                    ForEach(related.suggested) { artist in
                        SuggestedArtistButton(artist: artist, session: session)
                            .frame(width: Self.similarSide)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, Spacing.l, for: .scrollContent)
        }
        .padding(.bottom, Spacing.xl)
    }

    private static let similarSide: CGFloat = 120

    @concurrent
    private nonisolated static func guests(of key: String, albums: [AlbumRow], tracks: [TrackRow]) async -> [TrackRow] {
        guard let artist = Discography.artist(key: key, albums: albums, tracks: tracks) else { return [] }
        return Discography.guestTracks(of: artist, albums: albums, tracks: tracks)
    }

    private var anchors: [String: String] {
        Dictionary(uniqueKeysWithValues: sections.compactMap { section in
            section.items.first.map { ($0.id, section.letter) }
        })
    }

    private func tile(_ album: AlbumRow) -> some View {
        NavigationLink(value: MobileRoute.album(album.id)) {
            AlbumTile(album: album, covers: session.covers)
        }
        .buttonStyle(.plain)
        .albumContextMenu(album, covers: session.covers) { albumActions(album) }
    }

    private func row(_ album: AlbumRow) -> some View {
        NavigationLink(value: MobileRoute.album(album.id)) {
            AlbumListRow(album: album, covers: session.covers)
        }
        .buttonStyle(.plain)
        .albumContextMenu(album, covers: session.covers) { albumActions(album) }
    }

    @ViewBuilder
    private func albumActions(_ album: AlbumRow) -> some View {
        Button("Play", systemImage: "play") {
            playback.playInOrder(playback.albumTrackIDs(album.id))
        }
        Button("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward") {
            playback.playNext(playback.albumTrackIDs(album.id))
        }
        Button("Play Last", systemImage: "text.line.last.and.arrowtriangle.forward") {
            playback.enqueue(playback.albumTrackIDs(album.id))
        }
    }

    private func scopeTrackIDs() -> [String] {
        let filter: TrackFilter
        switch scope {
        case .all: filter = TrackFilter()
        case .compilations: filter = TrackFilter(compilationsOnly: true)
        case .artist(let key): filter = TrackFilter(artistKey: key)
        case .genre(let name): filter = TrackFilter(genre: name)
        }
        return filter.apply(to: session.content.tracks).sorted(using: TrackSort(.album)).map(\.id)
    }

    @concurrent
    private nonisolated static func arrange(
        _ albums: [AlbumRow], scope: Scope, order: Order, query: String
    ) async -> (albums: [AlbumRow], sections: [LetterSection<AlbumRow>]) {
        let ordered = ordered(TrackFilter(search: query).apply(to: albums), scope: scope, order: order)
        guard scope == .all, let first = ordered.first, order.letterKey(first) != nil else { return (ordered, []) }
        let sections = LetterIndex.sections(ordered) { order.letterKey($0) ?? "" }
        return (sections.flatMap(\.items), sections)
    }

    private nonisolated static func ordered(_ albums: [AlbumRow], scope: Scope, order: Order) -> [AlbumRow] {
        let shown: [AlbumRow]
        switch scope {
        case .all: shown = albums
        case .compilations: shown = albums.filter(\.isCompilation)
        case .artist(let key): shown = albums.filter { $0.artistKey == key }
        case .genre(let name): shown = albums.filter { $0.genres.contains(name) }
        }
        switch order {
        case .artist:
            return shown
        case .name:
            return shown.sorted { ($0.sortName, $0.id) < ($1.sortName, $1.id) }
        case .year:
            return shown.sorted { ($1.year, $0.sortName, $0.id) < ($0.year, $1.sortName, $1.id) }
        case .dateAdded:
            return shown.sorted { ($0.dateAdded ?? .distantPast, $0.id) > ($1.dateAdded ?? .distantPast, $1.id) }
        }
    }
}

private struct AlbumListRow: View {
    let album: AlbumRow
    let covers: CoverArtCache

    var body: some View {
        HStack(spacing: Spacing.m) {
            CoverView(id: album.coverArt, size: .grid, covers: covers)
                .frame(width: Self.coverSide, height: Self.coverSide)
                .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.thumbnail, style: .continuous)
                        .strokeBorder(.primary.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline)
                }
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(album.name.isEmpty ? String(localized: "Unknown Album") : album.name)
                    .font(.body)
                    .foregroundStyle(.primary)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Spacing.s)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.separator)
                .frame(height: Stroke.hairline)
                .padding(.leading, Self.coverSide + Spacing.m)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var detail: String {
        let year = album.year > 0 ? String(album.year) : nil
        return [album.artist.isEmpty ? nil : album.artist, year].compactMap(\.self).joined(separator: " · ")
    }

    private static let coverSide: CGFloat = 56
    private static let edgeOpacity = 0.12
}

private struct BiographySheet: View {
    let name: String
    let text: String

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(text)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Spacing.l)
                    .textSelection(.enabled)
            }
            .navigationTitle(name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#endif
