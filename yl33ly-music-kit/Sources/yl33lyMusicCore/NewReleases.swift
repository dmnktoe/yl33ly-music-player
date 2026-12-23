import Foundation
import LibraryStore
import NavidromeKit
import Observation
import OSLog

@Observable
public final class NewReleases {
    private nonisolated struct Stored: Codable {
        var checked: Date
        var releases: [NewRelease]
    }

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "NewReleases")
    private static let interval: TimeInterval = 24 * 60 * 60
    private static let retryInterval: TimeInterval = 60 * 60
    private static let requestGap: Duration = .milliseconds(1100)

    public private(set) var items: [NewReleaseItem] = []
    public private(set) var isChecking = false
    public private(set) var hasFailed = false
    public private(set) var lastCheck: Date?

    private var releases: [NewRelease] = []
    private let client: SubsonicClient
    private let content: LibraryContent
    private let file: URL
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var lastFailure: Date?

    public static var isEnabled: Bool {
        AppProfile.defaults.bool(forKey: SettingsKey.showsNewReleases) && OutsideService.musicBrainz.isEnabled
    }

    init(client: SubsonicClient, content: LibraryContent, location: LibraryLocation) {
        self.client = client
        self.content = content
        file = location.supportDirectory.appending(path: "new-releases.json")
        guard let data = try? Data(contentsOf: file), let stored = try? JSONDecoder().decode(Stored.self, from: data) else { return }
        lastCheck = stored.checked
        releases = stored.releases
    }

    static func isDue(lastCheck: Date?, lastFailure: Date?, now: Date) -> Bool {
        if let lastFailure, abs(now.timeIntervalSince(lastFailure)) < retryInterval { return false }
        guard let lastCheck else { return true }
        return abs(now.timeIntervalSince(lastCheck)) >= interval
    }

    public func arrange() async {
        let arranged = await NewReleaseItem.arrange(releases, albums: content.albums, covers: content.artistCovers, now: Date())
        guard !Task.isCancelled else { return }
        items = arranged
    }

    public func settingsChanged() {
        lastFailure = nil
        if Self.isEnabled { checkIfDue() } else { cancel() }
    }

    func checkIfDue() {
        guard Self.isEnabled, AppProfile.demoTrackCount == nil, task == nil, content.isLoaded, !content.tracks.isEmpty,
              Self.isDue(lastCheck: lastCheck, lastFailure: lastFailure, now: Date()) else { return }
        isChecking = true
        hasFailed = false
        task = Task {
            await check()
            guard !Task.isCancelled else { return }
            isChecking = false
            task = nil
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        isChecking = false
    }

    private func check() async {
        do {
            let found = try await load()
            try Task.checkCancellation()
            let now = Date()
            releases = found
            lastCheck = now
            lastFailure = nil
            try JSONEncoder().encode(Stored(checked: now, releases: found)).write(to: file, options: .atomic)
            Self.log.info("\(found.count) new and upcoming releases loaded")
            await arrange()
        } catch {
            guard !Task.isCancelled else { return }
            hasFailed = true
            lastFailure = Date()
            Self.log.error("New releases not loaded: \(String(describing: error), privacy: .private)")
        }
    }

    private func load() async throws -> [NewRelease] {
        let followed = await FollowedArtists.pick(from: content.tracks)
        let known = Dictionary(
            try await client.artists().artists.map { ($0.id, $0.musicBrainzID) }, uniquingKeysWith: { first, _ in first }
        )
        var artistKeys: [String: String] = [:]
        var ids: [String] = []
        for key in followed {
            guard let id = known[key]?.flatMap({ UUID(uuidString: $0) })?.uuidString.lowercased(),
                  artistKeys.updateValue(key, forKey: id) == nil else { continue }
            ids.append(id)
        }
        var found: [NewRelease] = []
        var seen: Set<String> = []
        for start in stride(from: 0, to: ids.count, by: ReleaseGroupSearch.artistsPerRequest) {
            if start > 0 { try await Task.sleep(for: Self.requestGap) }
            let chunk = Array(ids[start..<min(start + ReleaseGroupSearch.artistsPerRequest, ids.count)])
            found += try await MusicBrainz.releaseGroups(artistKeys: artistKeys, artistIDs: chunk).filter { seen.insert($0.id).inserted }
        }
        return found
    }
}

extension MusicBrainz {
    fileprivate static func releaseGroups(artistKeys: [String: String], artistIDs: [String]) async throws -> [NewRelease] {
        guard let url = ReleaseGroupSearch.url(artistIDs: artistIDs, now: Date()) else { return [] }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("yl33lyMusic/\(AppProfile.version) ( \(AppProfile.repositoryURL.absoluteString) )", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await OutsideService.musicBrainz.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try ReleaseGroupSearch.decode(data, artistKeys: artistKeys)
    }
}
