import Foundation

public nonisolated enum HomeSection: String, CaseIterable, Identifiable, Sendable {
    case continueListening, randomSongs, recentlyAdded, favorites, recentlyPlayed, newReleases
    case featuredMix = "dailyMix"
    case smartPlaylists, playlists, madeForYou
    case artists, artistSuggestions, decades

    public var id: Self { self }

    public var title: String {
        switch self {
        case .continueListening: String(localized: "Continue Listening")
        case .randomSongs: String(localized: "Random Songs")
        case .recentlyPlayed: String(localized: "Recently Played")
        case .favorites: String(localized: "Favorites")
        case .recentlyAdded: String(localized: "Recently Added")
        case .newReleases: String(localized: "New Releases")
        case .featuredMix: String(localized: "Mix for the Time of Day")
        case .madeForYou: String(localized: "Made for You")
        case .playlists: String(localized: "Playlists")
        case .smartPlaylists: String(localized: "Smart Playlists")
        case .artists: String(localized: "Artist Spotlight")
        case .artistSuggestions: String(localized: "Artists You Might Like")
        case .decades: String(localized: "Decades")
        }
    }

    public var systemImage: String {
        switch self {
        case .continueListening: "play.circle"
        case .randomSongs: "shuffle"
        case .recentlyPlayed: "clock.arrow.circlepath"
        case .favorites: "heart"
        case .recentlyAdded: "plus.square.on.square"
        case .newReleases: "calendar.badge.plus"
        case .featuredMix: "sun.horizon"
        case .madeForYou: "wand.and.stars"
        case .playlists: "music.note.list"
        case .smartPlaylists: "gearshape.2"
        case .artists: "music.mic"
        case .artistSuggestions: "person.2.wave.2"
        case .decades: "calendar"
        }
    }
}

public nonisolated struct HomeLayout: RawRepresentable, Equatable, Sendable {
    public nonisolated struct Entry: Identifiable, Equatable, Sendable {
        public var section: HomeSection
        public var isShown: Bool

        public var id: HomeSection { section }

        public init(section: HomeSection, isShown: Bool) {
            self.section = section
            self.isShown = isShown
        }
    }

    public var entries: [Entry]

    public init(entries: [Entry]) {
        self.entries = entries
    }

    public init?(rawValue: String) {
        var seen = Set<HomeSection>()
        var entries: [Entry] = []
        for token in rawValue.split(separator: Self.separator) {
            let isHidden = token.hasPrefix(Self.hiddenMark)
            let name = isHidden ? String(token.dropFirst(Self.hiddenMark.count)) : String(token)
            guard let section = HomeSection(rawValue: name), seen.insert(section).inserted else { continue }
            entries.append(Entry(section: section, isShown: !isHidden))
        }
        for (index, section) in HomeSection.allCases.enumerated() where !seen.contains(section) {
            let previous = index > 0 ? HomeSection.allCases[index - 1] : nil
            let position = entries.firstIndex { $0.section == previous }.map { $0 + 1 } ?? 0
            entries.insert(Entry(section: section, isShown: true), at: position)
        }
        self.entries = entries
    }

    public var rawValue: String {
        entries.map { ($0.isShown ? "" : Self.hiddenMark) + $0.section.rawValue }.joined(separator: String(Self.separator))
    }

    public var shown: [HomeSection] { entries.filter(\.isShown).map(\.section) }

    public static let standard = HomeLayout(entries: HomeSection.allCases.map { Entry(section: $0, isShown: true) })

    private static let separator: Character = ","
    private static let hiddenMark = "!"
}
