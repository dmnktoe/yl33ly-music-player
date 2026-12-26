import Foundation

public enum TrackMood: String, CaseIterable, Sendable, Codable {
    case energetic, chill, happy, melancholic, party, romantic, focus, dark

    public static func moods(of labels: some Sequence<String>, bpm: Int = 0) -> Set<TrackMood> {
        var moods = Set<TrackMood>()
        for label in labels {
            let padded = padded(label)
            for mood in allCases where mood.fragments.contains(where: { padded.contains($0) }) {
                moods.insert(mood)
            }
        }
        if bpm >= fastTempo, !moods.contains(.chill) { moods.insert(.energetic) }
        return moods
    }

    private static func padded(_ label: String) -> String {
        let words = label.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .joined(separator: " ")
        return " \(words) "
    }

    private var fragments: [String] {
        switch self {
        case .energetic:
            ["energetic", "energy", "upbeat", "anthemic", " fast ", "drum and bass", "drum bass", " dnb ", "techno", "hardstyle",
             "hardcore", "thrash", "punk", "speed metal"]
        case .chill:
            ["chill", "ambient", "downtempo", "lo fi", "lofi", "relax", " calm", "mellow", "peaceful", "soothing", "trip hop",
             "new age", "laid back"]
        case .happy:
            ["happy", "feel good", "feelgood", "cheerful", "uplifting", "joyful", "joyous", "sunny", "playful"]
        case .melancholic:
            ["melanchol", " sad ", "sadness", "bittersweet", "heartbreak", "wistful", "lonely", "longing", "depressive", "slowcore"]
        case .party:
            ["party", "disco", " dance ", " house ", " edm ", " club ", "reggaeton", "dancehall"]
        case .romantic:
            ["romantic", " love ", "love song", "sensual", " sexy "]
        case .focus:
            ["focus", "instrumental", " study", "concentration", "minimalism", "modern classical", "neoclassical", "solo piano"]
        case .dark:
            [" dark ", "darkwave", "ominous", "sinister", "nocturnal", "gothic", " doom "]
        }
    }

    private static let fastTempo = 130
}
