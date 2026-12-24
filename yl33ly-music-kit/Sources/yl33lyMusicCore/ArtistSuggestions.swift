import Foundation
import LibraryStore
import NavidromeKit
import Observation
import OSLog

@Observable
public final class ArtistSuggestions {
    private nonisolated struct Stored: Codable {
        var checked: Date
        var artists: [SuggestedArtist]
    }

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "ArtistSuggestions")
    private static let seedCount = 5
    private static let shelfLimit = 20
    private static let pageLimit = 3

    public private(set) var shelf: [SuggestedArtist] = []

    private let client: SubsonicClient
    private let content: LibraryContent
    private let file: URL
    @ObservationIgnored private var found: [SuggestedArtist] = []
    @ObservationIgnored private var lastCheck: Date?
    @ObservationIgnored private var lastFailure: Date?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var entries: [String: [SimilarArtistEntry]] = [:]
    @ObservationIgnored private var library: (revision: Int, artists: LibraryArtists)?

    static var isShelfEnabled: Bool {
        OutsideService.listenBrainz.isEnabled
            && AppProfile.defaults.object(forKey: SettingsKey.showsArtistSuggestions) as? Bool ?? true
    }

    init(client: SubsonicClient, content: LibraryContent, location: LibraryLocation) {
        self.client = client
        self.content = content
        file = location.supportDirectory.appending(path: "artist-suggestions.json")
        guard let data = try? Data(contentsOf: file), let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        lastCheck = stored.checked
        found = stored.artists
    }

    // MARK: - Artist Page

    public func related(from info: ArtistInfo) -> RelatedArtists {
        let library = LibraryArtists(knownArtists)
        var result = RelatedArtists()
        result.known = Array(info.similarArtists.lazy.compactMap { library.artist(key: $0.id) }.prefix(Self.pageLimit))
        return result
    }

    public func extend(_ related: RelatedArtists, artistID: String, name: String) async -> RelatedArtists {
        guard related.known.count < Self.pageLimit, OutsideService.listenBrainz.isEnabled, AppProfile.demoTrackCount == nil,
              let id = UUID(uuidString: artistID)?.uuidString.lowercased() else { return related }
        let similar: [SimilarArtistEntry]
        if let cached = entries[id] {
            similar = cached
        } else {
            do {
                similar = try await Self.fetch([id])
                entries[id] = similar
            } catch {
                logFailure(error)
                return related
            }
        }
        let library = await libraryArtists()
        var result = related
        var seen = Set(related.known.map(\.id))
        let matches = similar
            .compactMap { library.artist(musicBrainzID: $0.id, name: $0.name) }
            .filter { seen.insert($0.id).inserted }
        result.known += matches.prefix(Self.pageLimit - result.known.count)
        result.suggested = Array(
            SimilarArtistEntry.suggestions(from: similar, seeds: [id: name], library: library)
                .prefix(Self.pageLimit - result.known.count)
        )
        return result
    }

    // MARK: - Home

    public func arrange() {
        let library = LibraryArtists(knownArtists)
        shelf = Array(found.filter { library.artist(musicBrainzID: $0.id, name: $0.name) == nil }.prefix(Self.shelfLimit))
    }

    public func settingsChanged() {
        lastFailure = nil
        if Self.isShelfEnabled { checkIfDue() } else { cancel() }
    }

    func checkIfDue() {
        guard Self.isShelfEnabled, AppProfile.demoTrackCount == nil, task == nil, content.isLoaded, !content.tracks.isEmpty,
              NewReleases.isDue(lastCheck: lastCheck, lastFailure: lastFailure, now: Date()) else { return }
        task = Task {
            await check()
            guard !Task.isCancelled else { return }
            task = nil
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    private func check() async {
        do {
            let library = await libraryArtists()
            var seeds: [String: String] = [:]
            var ids: [String] = []
            for key in await FollowedArtists.pick(from: content.tracks) where ids.count < Self.seedCount {
                guard let artist = library.artist(key: key), let id = library.musicBrainzID(key: key), seeds[id] == nil else { continue }
                seeds[id] = artist.name
                ids.append(id)
            }
            let similar = ids.isEmpty ? [] : try await Self.fetch(ids)
            try Task.checkCancellation()
            let now = Date()
            found = Array(
                SimilarArtistEntry.suggestions(from: similar, seeds: seeds, library: library).prefix(Self.shelfLimit * 2)
            )
            lastCheck = now
            lastFailure = nil
            arrange()
            try JSONEncoder().encode(Stored(checked: now, artists: found)).write(to: file, options: .atomic)
            Self.log.info("\(self.found.count) artist suggestions loaded")
        } catch {
            guard !Task.isCancelled else { return }
            lastFailure = Date()
            logFailure(error)
        }
    }

    // MARK: - Data

    private var knownArtists: [RelatedArtists.Known] {
        content.browser.artists(genre: nil).map { RelatedArtists.Known(id: $0.id, name: $0.name) }
    }

    private func libraryArtists() async -> LibraryArtists {
        let revision = content.revision
        if let library, library.revision == revision { return library.artists }
        let known = knownArtists
        guard let artists = try? await client.artists().artists else { return LibraryArtists(known) }
        var ids: [String: String] = [:]
        for artist in artists { ids[artist.id] = artist.musicBrainzID }
        let result = LibraryArtists(known, musicBrainzIDs: ids)
        library = (revision, result)
        return result
    }

    private func logFailure(_ error: any Error) {
        guard !Task.isCancelled else { return }
        Self.log.error("Similar artists not loaded: \(String(describing: error), privacy: .private)")
    }

    private static func fetch(_ artistIDs: [String]) async throws -> [SimilarArtistEntry] {
        let (data, response) = try await OutsideService.listenBrainz.data(for: SimilarArtistEntry.request(artistIDs: artistIDs))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode([SimilarArtistEntry].self, from: data)
    }
}
