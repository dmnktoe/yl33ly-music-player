import Foundation
import LibraryStore
import OSLog

public final class MoodTags {
    nonisolated struct Entry: Codable, Sendable {
        var checked: Date
        var tags: [String]
    }

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "MoodTags")
    private static let batchSize = 100
    private static let lifetime: TimeInterval = 90 * 86_400

    private let file: URL
    private var entries: [String: Entry]

    static var isEnabled: Bool {
        OutsideService.listenBrainz.isEnabled && AppProfile.defaults.bool(forKey: SettingsKey.usesMoodTags)
            && AppProfile.demoTrackCount == nil
    }

    init(location: LibraryLocation) {
        file = location.supportDirectory.appending(path: "mood-tags.json")
        entries = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([String: Entry].self, from: $0) } ?? [:]
    }

    func tags(for rows: [TrackRow]) -> [String: [String]] {
        guard Self.isEnabled else { return [:] }
        var result: [String: [String]] = [:]
        for row in rows {
            guard let id = row.musicBrainzID?.lowercased(), let tags = entries[id]?.tags, !tags.isEmpty else { continue }
            result[row.id] = tags
        }
        return result
    }

    func load(for rows: [TrackRow]) async -> Bool {
        guard Self.isEnabled else { return false }
        let now = Date()
        let missing = Set(rows.compactMap { $0.musicBrainzID.flatMap(UUID.init(uuidString:))?.uuidString.lowercased() })
            .filter { id in entries[id].map { now.timeIntervalSince($0.checked) > Self.lifetime } ?? true }
            .sorted()
        guard !missing.isEmpty else { return false }
        var hasLoaded = false
        do {
            for start in stride(from: 0, to: missing.count, by: Self.batchSize) {
                let ids = Array(missing[start..<min(start + Self.batchSize, missing.count)])
                let (data, response) = try await OutsideService.listenBrainz.data(for: RecordingTags.request(recordingIDs: ids))
                guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let tags = try await RecordingTags.decode(data)
                for id in ids { entries[id] = Entry(checked: now, tags: tags[id] ?? []) }
                hasLoaded = true
            }
        } catch {
            if !Task.isCancelled {
                Self.log.error("Mood tags not loaded: \(String(describing: error), privacy: .private)")
            }
        }
        if hasLoaded { save() }
        return hasLoaded
    }

    private func save() {
        do {
            try JSONEncoder().encode(entries).write(to: file, options: .atomic)
        } catch {
            Self.log.error("Mood tags not saved: \(String(describing: error), privacy: .private)")
        }
    }
}

nonisolated struct RecordingTags: Decodable, Sendable {
    struct Tag: Decodable, Sendable {
        let tag: String
    }

    struct Groups: Decodable, Sendable {
        let recording: [Tag]?
        let releaseGroup: [Tag]?

        enum CodingKeys: String, CodingKey {
            case recording
            case releaseGroup = "release_group"
        }
    }

    let tag: Groups?

    private var moodTags: [String] {
        let tags = (tag?.recording ?? []) + (tag?.releaseGroup ?? [])
        return Set(tags.map(\.tag)).filter { !TrackMood.moods(of: [$0]).isEmpty }.sorted()
    }

    static func request(recordingIDs: [String]) throws -> URLRequest {
        var request = URLRequest(url: endpoint, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(Body(recordingIDs: recordingIDs))
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    @concurrent
    static func decode(_ data: Data) async throws -> [String: [String]] {
        try JSONDecoder().decode([String: RecordingTags].self, from: data).mapValues(\.moodTags)
    }

    private struct Body: Encodable {
        let recordingIDs: [String]
        let inc = "tag"

        enum CodingKeys: String, CodingKey {
            case inc
            case recordingIDs = "recording_mbids"
        }
    }

    private static let endpoint = URL(string: "https://api.listenbrainz.org/1/metadata/recording/")!
}
