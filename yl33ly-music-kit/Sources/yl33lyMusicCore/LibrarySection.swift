import Foundation

public nonisolated enum LibrarySection: String, CaseIterable, Identifiable, Sendable {
    case songs, artists, albums, compilations, genres, playlists, radio, statistics, downloaded

    public static let homeSymbol = "house"

    public var id: Self { self }

    public var title: String {
        switch self {
        case .songs: String(localized: "Songs")
        case .artists: String(localized: "Artists")
        case .albums: String(localized: "Albums")
        case .compilations: String(localized: "Compilations")
        case .genres: String(localized: "Genres")
        case .playlists: String(localized: "Playlists")
        case .radio: String(localized: "Radio")
        case .statistics: String(localized: "Statistics")
        case .downloaded: String(localized: "Downloaded")
        }
    }

    public var systemImage: String {
        switch self {
        case .songs: "music.note"
        case .artists: "music.mic"
        case .albums: "square.stack"
        case .compilations: "person.2.crop.square.stack"
        case .genres: "music.quarternote.3"
        case .playlists: "music.note.list"
        case .radio: "dot.radiowaves.left.and.right"
        case .statistics: "chart.bar.xaxis"
        case .downloaded: "arrow.down.circle"
        }
    }
}

extension LibrarySection {
    public var sidebarItem: SidebarItem {
        switch self {
        case .songs: .music
        case .artists: .artists
        case .albums: .albums
        case .compilations: .compilations
        case .genres: .genres
        case .playlists: .playlists
        case .radio: .radio
        case .statistics: .statistics
        case .downloaded: .downloaded
        }
    }
}
