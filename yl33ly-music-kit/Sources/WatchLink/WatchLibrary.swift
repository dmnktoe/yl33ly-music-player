import Foundation

public struct WatchItem: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var subtitle: String
    public var cover: String?
    public var count: Int?

    public init(id: String, title: String, subtitle: String = "", cover: String? = nil, count: Int? = nil) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.cover = cover
        self.count = count
    }
}

public enum WatchSmartList: String, Codable, Sendable, CaseIterable, Identifiable {
    case favorites
    case recentlyAdded
    case recentlyPlayed
    case mostPlayed
    case topRated

    public var id: String { rawValue }
}

public struct WatchSmartListSummary: Codable, Sendable, Hashable, Identifiable {
    public var list: WatchSmartList
    public var count: Int

    public init(list: WatchSmartList, count: Int) {
        self.list = list
        self.count = count
    }

    public var id: String { list.rawValue }
}

public enum WatchCollection: Codable, Sendable, Hashable {
    case album(String)
    case playlist(String)
    case smartList(WatchSmartList)
}

public struct WatchLibrary: Codable, Sendable, Equatable {
    public var recentAlbums: [WatchItem]
    public var mixes: [WatchItem]
    public var playlists: [WatchItem]
    public var stations: [WatchItem]
    public var smartLists: [WatchSmartListSummary]

    public init(
        recentAlbums: [WatchItem] = [], mixes: [WatchItem] = [], playlists: [WatchItem] = [],
        stations: [WatchItem] = [], smartLists: [WatchSmartListSummary] = []
    ) {
        self.recentAlbums = recentAlbums
        self.mixes = mixes
        self.playlists = playlists
        self.stations = stations
        self.smartLists = smartLists
    }

    public static let empty = WatchLibrary()

    public var isEmpty: Bool {
        recentAlbums.isEmpty && mixes.isEmpty && playlists.isEmpty && stations.isEmpty && smartLists.allSatisfy { $0.count == 0 }
    }

    public static let recentAlbumLimit = 8
    public static let mixLimit = 8
    public static let playlistLimit = 40
    public static let stationLimit = 30
}

public struct WatchTrack: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var artist: String
    public var duration: Int
    public var cover: String?
    public var isStarred: Bool

    public init(id: String, title: String, artist: String, duration: Int = 0, cover: String? = nil, isStarred: Bool = false) {
        self.id = id
        self.title = title
        self.artist = artist
        self.duration = duration
        self.cover = cover
        self.isStarred = isStarred
    }
}

public struct WatchTrackList: Codable, Sendable, Equatable {
    public var collection: WatchCollection
    public var title: String
    public var subtitle: String
    public var cover: String?
    public var tracks: [WatchTrack]
    public var total: Int

    public init(collection: WatchCollection, title: String, subtitle: String, cover: String? = nil, tracks: [WatchTrack], total: Int) {
        self.collection = collection
        self.title = title
        self.subtitle = subtitle
        self.cover = cover
        self.tracks = tracks
        self.total = total
    }

    public var hiddenCount: Int { max(0, total - tracks.count) }

    public static let limit = 100
}

public struct WatchQueueEntry: Codable, Sendable, Hashable, Identifiable {
    public var id: Int
    public var track: WatchTrack

    public init(id: Int, track: WatchTrack) {
        self.id = id
        self.track = track
    }
}

public struct WatchQueue: Codable, Sendable, Equatable {
    public var current: WatchQueueEntry?
    public var upcoming: [WatchQueueEntry]
    public var total: Int

    public init(current: WatchQueueEntry? = nil, upcoming: [WatchQueueEntry] = [], total: Int = 0) {
        self.current = current
        self.upcoming = upcoming
        self.total = total
    }

    public var hiddenCount: Int { max(0, total - upcoming.count) }

    public static let limit = 50
}
