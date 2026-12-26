import LibraryStore
import Observation

@Observable
public final class TrackFacetFilter {
    public var selection: TrackFacet?
    public private(set) var facets = TrackFacets()

    public init() {}

    public func includes(_ row: TrackRow) -> Bool {
        facets.contains(row.id, in: selection)
    }

    public func update(_ rows: [TrackRow], moodTags: MoodTags) async {
        await arrange(rows, moodTags: moodTags)
        guard !Task.isCancelled, await moodTags.load(for: rows), !Task.isCancelled else { return }
        await arrange(rows, moodTags: moodTags)
    }

    private func arrange(_ rows: [TrackRow], moodTags: MoodTags) async {
        let arranged = await TrackFacets.make(rows, tags: moodTags.tags(for: rows))
        guard !Task.isCancelled else { return }
        facets = arranged
        if let selection, !arranged.all.contains(selection) { self.selection = nil }
    }
}

extension TrackFacet {
    public var title: String {
        switch self {
        case .mood(let mood): mood.title
        case .genre(let name): name
        }
    }
}

extension TrackMood {
    public var title: String {
        switch self {
        case .energetic: String(localized: "Energetic")
        case .chill: String(localized: "Chill")
        case .happy: String(localized: "Happy")
        case .melancholic: String(localized: "Melancholic")
        case .party: String(localized: "Party")
        case .romantic: String(localized: "Romantic")
        case .focus: String(localized: "Focus")
        case .dark: String(localized: "Dark")
        }
    }

    public var systemImage: String {
        switch self {
        case .energetic: "bolt.fill"
        case .chill: "leaf.fill"
        case .happy: "sun.max.fill"
        case .melancholic: "cloud.rain.fill"
        case .party: "party.popper.fill"
        case .romantic: "heart.fill"
        case .focus: "scope"
        case .dark: "moon.stars.fill"
        }
    }
}
