import Foundation

public nonisolated enum OutsideService: String, CaseIterable, Identifiable, Sendable {
    case musicBrainz
    case stationWebsites

    public var id: Self { self }

    @MainActor
    public var key: String {
        switch self {
        case .musicBrainz: SettingsKey.usesMusicBrainz
        case .stationWebsites: SettingsKey.usesStationWebsites
        }
    }

    public var isOnByDefault: Bool {
        switch self {
        case .musicBrainz, .stationWebsites: true
        }
    }

    public var title: String {
        switch self {
        case .musicBrainz: "MusicBrainz"
        case .stationWebsites: String(localized: "Station Icons")
        }
    }

    public var systemImage: String {
        switch self {
        case .musicBrainz: "music.quarternote.3"
        case .stationWebsites: "dot.radiowaves.left.and.right"
        }
    }

    public var privacyNote: String {
        switch self {
        case .musicBrainz:
            String(localized: "Details about artists and the full track lists of albums. Sends the MusicBrainz IDs of the artists and albums you open to musicbrainz.org.")
        case .stationWebsites:
            String(localized: "Icons of internet radio stations. Loads the homepage of each station shown.")
        }
    }

    @MainActor
    public var isEnabled: Bool { isEnabled(in: AppProfile.defaults) }

    @MainActor
    func isEnabled(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: key) as? Bool ?? isOnByDefault
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        guard await isEnabled, let session = Self.sessions[self] else { throw URLError(.cancelled) }
        return try await session.data(for: request)
    }

    public func cancelRequests() {
        Self.sessions[self]?.getAllTasks { tasks in
            for task in tasks { task.cancel() }
        }
    }

    private static let sessions = Dictionary(uniqueKeysWithValues: allCases.map { ($0, URLSession(configuration: .default)) })
}
