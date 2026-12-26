import DesignSystem
import Testing

struct GenreTileTests {
    @Test func aFamilyGivesItsGenresTheirSymbols() {
        #expect(GenreStyle(genre: "Rock").symbol == "guitar")
        #expect(GenreStyle(genre: "Rock").accent == "bolt")
        #expect(GenreStyle(genre: "Hip-Hop").symbol == "crown")
        #expect(GenreStyle(genre: "Deutschrap").symbol == "crown")
        #expect(GenreStyle(genre: "R&B").symbol == "hearts")
        #expect(GenreStyle(genre: "Hörspiel").symbol == "text.book.closed.fill")
    }

    @Test func theMoreSpecificFamilyWins() {
        #expect(GenreStyle(genre: "Classic Rock").symbol == "guitar")
        #expect(GenreStyle(genre: "Punk Rock").symbol == "safetyPin")
        #expect(GenreStyle(genre: "Reggaeton").symbol == "sun.max.fill")
        #expect(GenreStyle(genre: "Dancehall").symbol == "sun.horizon.fill")
        #expect(GenreStyle(genre: "Trip-Hop").symbol == "moon")
        #expect(GenreStyle(genre: "Synthpop").symbol == "wave")
        #expect(GenreStyle(genre: "K-Pop").symbol == "star")
    }

    @Test func shortNamesMatchWholeWordsOnly() {
        #expect(GenreStyle(genre: "Ska").symbol == "sun.horizon.fill")
        #expect(GenreStyle(genre: "Skate").symbol != "sun.horizon.fill")
    }

    @Test func spellingDoesNotChangeTheStyle() {
        #expect(GenreStyle(genre: "HIP HOP") == GenreStyle(genre: "hip-hop"))
        #expect(GenreStyle(genre: "Drum & Bass") == GenreStyle(genre: "drum bass"))
    }

    @Test func genresOfOneFamilyDifferInHue() {
        let hues = Set(["Rock", "Hard Rock", "Soft Rock", "Garage Rock", "Krautrock"].map { GenreStyle(genre: $0).hue })
        #expect(hues.count > 1)
    }

    @Test func everyHueStaysOnTheWheel() {
        for genre in ["Metal", "Death Metal", "Nu Metal", "Schlager", "Rock", "Zydeco", "Experimental", ""] {
            #expect((0..<1).contains(GenreStyle(genre: genre).hue))
        }
    }

    @Test func anUnknownGenreKeepsItsStyle() {
        let style = GenreStyle(genre: "Zydeco")
        #expect(!style.symbol.isEmpty)
        #expect(style == GenreStyle(genre: "Zydeco"))
    }

    @Test("The dance genres do not share one symbol")
    func danceGenres() {
        let symbols = Set(["Drum & Bass", "Trance", "Club", "Techno", "Dance", "Dubstep", "House"].map { GenreStyle(genre: $0).symbol })
        #expect(symbols.count == 7)
    }
}
