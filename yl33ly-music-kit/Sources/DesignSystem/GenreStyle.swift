import Foundation

public struct GenreStyle: Sendable, Equatable {
    public let symbol: String
    public let accent: String
    public let hue: Double

    public init(genre: String) {
        let words = genre.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .joined(separator: " ")
        let padded = " \(words) "
        let hash = Self.hash(words)
        let drift = (Double(hash % Self.driftSteps) / Double(Self.driftSteps) - 0.5) * Self.driftRange
        if let family = Self.families.first(where: { family in family.fragments.contains { padded.contains($0) } }) {
            symbol = family.symbol
            accent = family.accent
            hue = Self.wrapped(family.hue + drift)
        } else {
            symbol = Self.fallbackSymbols[Int(hash % UInt64(Self.fallbackSymbols.count))]
            accent = Self.fallbackAccent
            hue = Double((hash >> 8) % Self.hueSteps) / Double(Self.hueSteps)
        }
    }

    public static func wrapped(_ hue: Double) -> Double {
        let rest = hue.truncatingRemainder(dividingBy: 1)
        return rest < 0 ? rest + 1 : rest
    }

    private struct Family {
        let fragments: [String]
        let symbol: String
        let accent: String
        let hue: Double

        init(_ fragments: [String], _ symbol: String, _ accent: String, _ hue: Double) {
            self.fragments = fragments
            self.symbol = symbol
            self.accent = accent
            self.hue = hue
        }
    }

    private static let driftSteps: UInt64 = 61
    private static let driftRange = 0.06
    private static let hueSteps: UInt64 = 360
    private static let fallbackAccent = "sparkle"
    private static let fallbackSymbols = [
        "music.note", "music.quarternote.3", "headphones", "music.mic", "radio.fill", "metronome.fill", "tuningfork"
    ]

    private static let families: [Family] = [
        Family(["christmas", "xmas", "holiday", "weihnacht"], "snowflake", "sparkle", 0.55),
        Family(["soundtrack", "score", " ost ", "film", "movie", "anime"], "film.fill", "star.fill", 0.58),
        Family(["game"], "gamecontroller.fill", "bolt", 0.42),
        Family(["musical", "broadway", "show tunes", "cabaret", "kabarett", "comedy"], "theatermasks.fill", "star.fill", 0.82),
        Family(["audiobook", "horbuch", "horspiel", "spoken", "podcast", "speech"], "text.book.closed.fill", "quote.bubble.fill", 0.08),
        Family(["children", "kinder", "kids", "lullab"], "teddybear.fill", "star.fill", 0.5),
        Family(["gospel", "christian", "worship", "spiritual"], "hands.sparkles.fill", "sun.max.fill", 0.14),
        Family(["latin", "salsa", "reggaeton", "bossa", "samba", "tango", "flamenco", "cumbia", "bachata"], "sun.max.fill", "flame.fill", 0.12),
        Family(["reggae", "dancehall", "rocksteady", " ska ", " dub "], "sun.horizon.fill", "leaf.fill", 0.37),
        Family(["metal", "grindcore", "deathcore", "djent"], "flame", "bolt", 0.99),
        Family(["funk", "disco", "boogie"], "mirrorBall", "sparkle", 0.86),
        Family(["ambient", "chill", "lo fi", "lofi", "downtempo", "new age", "meditat", "trip hop", "drone"], "moon", "sparkle", 0.7),
        Family(["dubstep", "brostep", "riddim"], "horn", "bolt", 0.74),
        Family(["house"], "house", "music.note", 0.11),
        Family(["drum and bass", "drum bass", " dnb ", "jungle", "breakbeat"], "speaker", "waveform", 0.66),
        Family(["trance", "goa"], "spiral", "sparkle", 0.72),
        Family(["club"], "cocktail", "sparkle", 0.88),
        Family(["techno", "hardstyle", "hard dance", "rave"], "smiley", "bolt", 0.62),
        Family(["dance", " edm "], "vinyl", "music.note", 0.59),
        Family(["electr", "elektr", "synth", "wave", " idm ", " ebm ", "glitch", "chiptune", "industrial"], "wave", "bolt", 0.49),
        Family(["grime", "drill"], "microphone", "bolt", 0.84),
        Family(["hip hop", "hiphop", "rap"], "crown", "sparkle", 0.79),
        Family([" r b ", "rnb", "rhythm and blues", "rhythm blues", "soul", "motown"], "hearts", "sparkle", 0.95),
        Family(["jazz", "swing", "bebop", "big band"], "music.quarternote.3", "moon.fill", 0.1),
        Family(["blues"], "guitar", "cloud.rain.fill", 0.6),
        Family(
            ["classical", "klassik", "baroque", "barock", "orchest", "symphon", "opera", "chamber", "choral", "piano"],
            "pianokeys", "music.note", 0.74
        ),
        Family(["country", "americana", "bluegrass"], "hat.widebrim.fill", "star.fill", 0.07),
        Family(["folk", "acoustic", "songwriter", "liedermacher"], "leaf.fill", "sun.max.fill", 0.3),
        Family(["world", "afro", "ethnic", "balkan", "arabic", "celtic"], "globe.europe.africa.fill", "music.note", 0.47),
        Family(["punk", "hardcore", " emo "], "safetyPin", "bolt", 0.16),
        Family(["schlager", "volksmusik", "chanson", "easy listening", "oldies"], "star.fill", "heart.fill", 0.97),
        Family(["shoegaze", "dream pop"], "flower", "sparkle", 0.38),
        Family(["indie", "alternative"], "cassette", "bolt", 0.44),
        Family(["hard rock"], "flyingGuitar", "flame.fill", 0.985),
        Family(["rock", "grunge"], "guitar", "bolt", 0.02),
        Family(["garage", "2 step"], "headphones", "sparkle", 0.27),
        Family(["hyperpop"], "butterfly", "sparkle", 0.83),
        Family(["pop"], "star", "sparkle", 0.9)
    ]

    private static func hash(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return hash
    }
}
