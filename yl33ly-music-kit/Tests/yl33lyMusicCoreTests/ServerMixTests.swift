import Foundation
import Testing
@testable import yl33lyMusicCore

private let importedComment = """
    Imported from playlist https://listenbrainz.org/playlist/00000000-0000-0000-0000-000000000000\r
    Updated on: 2026-12-22T10:05:12Z\r
    Tracks not matched:\r
     - Harvest Moon by Neil Young
    """
private let generatedComment = """
    Jams generated on Tue, 22 Dec 2026 08:14:03 CET with 1000 recommendations generated on Mon, 21 Dec 2026 02:00:00 UTC.\r
    Excluded by rating rules: \r
     - \r
    Excluded for being recent: 12
    """

@MainActor
@Suite("Server mixes")
struct ServerMixTests {
    private func comment(_ kind: String, _ slot: String, button: String? = nil) -> String {
        (["Built from what you play.", "Made by NaviBeat  ·  navibeat.app", "nb1:\(kind):\(slot):2026-12-22:affinity:50"]
            + [button].compactMap { $0 }).joined(separator: "\n")
    }

    private func playlist(_ name: String, _ comment: String? = nil) -> PlaylistsModel.Summary {
        PlaylistsModel.Summary(id: name, name: name, isReadOnly: false, trackIDs: [], mix: ServerMix(comment: comment))
    }

    private func date(day: Int = 22, hour: Int) throws -> Date {
        try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour)))
    }

    // MARK: - Recognition

    @Test("A mix with its button line")
    func fullMix() throws {
        let mix = try #require(ServerMix(comment: comment("timeofday", "morning", button: "nbui1:btn:sunrise:8A4B2A:Morning")))
        #expect(mix.kind == "timeofday")
        #expect(mix.slot == "morning")
        #expect(mix.label == "Morning")
        #expect(mix.systemImage == "sunrise")
        #expect(mix.tint == ServerMix.Tint(hex: "8A4B2A"))
    }

    @Test("Anything malformed or truncated is not a mix", arguments: [
        nil, "", "A playlist made by hand", "nb1:timeofday:morning:2026-12-22:affinity",
        "nb1:timeofday:morning:2026-12-22:affinity:50:7", "nb1:timeofday:morning:2026-12-22:affinity:",
        "nb1:timeofday:morning:2026-13-40:affinity:50", "nb1:timeofday:morning:2026:affinity:50",
        "nb1::morning:2026-12-22:affinity:50", "nb2:timeofday:morning:2026-12-22:affinity:50",
        "nbui1:btn:sunrise:8A4B2A:Morning", "nb1:control:control:2026-12-22:ready:0",
    ])
    func rejected(comment: String?) {
        #expect(ServerMix(comment: comment) == nil)
    }

    @Test("Windows line breaks and an unknown kind are fine")
    func unknownKind() throws {
        let mix = try #require(ServerMix(comment: "Text\r\nnb1:surprise:one:2026-12-22:affinity:12\r\n"))
        #expect(mix.kind == "surprise")
        #expect(mix.systemImage == "music.note")
        #expect(mix.label == nil)
    }

    @Test("The label keeps its colons")
    func labelWithColons() {
        let mix = ServerMix(comment: comment("artistradio", "artistradio-1", button: "nbui1:btn:radio:8A3B22:Radio: A. G. Cook"))
        #expect(mix?.label == "Radio: A. G. Cook")
    }

    @Test("An invalid colour drops the whole button line", arguments: ["#8A4B2A", "8A4B2", "8A4B2G", "", "+A4B2A"])
    func invalidColour(hex: String) throws {
        let mix = try #require(ServerMix(comment: comment("rediscover", "rediscover", button: "nbui1:btn:heart:\(hex):Again")))
        #expect(mix.label == nil)
        #expect(mix.systemImage == "clock.arrow.circlepath")
        #expect(mix.tint == ServerMix.Tint(hex: "1F5C57"))
    }

    @Test("An unknown glyph keeps the colour and the label, an empty label counts as none")
    func unknownGlyph() throws {
        let mix = try #require(ServerMix(comment: comment("onrepeat", "onrepeat", button: "nbui1:btn:rocket:1F4E79:")))
        #expect(mix.systemImage == "music.note")
        #expect(mix.tint == ServerMix.Tint(hex: "1F4E79"))
        #expect(mix.label == nil)
    }

    @Test("White text stays readable on every colour", arguments: ["F2A65A", "E8A317", "7C5CFF", "FFFFFF", "D4A017"])
    func contrast(hex: String) throws {
        let mix = try #require(ServerMix(comment: comment("dailymix", "dailymix-1", button: "nbui1:btn:waveform:\(hex):Daily")))
        #expect(mix.tint.contrastWithWhite >= ServerMix.Tint.minimumContrast)
    }

    @Test("The default looks need no darkening", arguments: [
        "rediscover", "newmusic", "onrepeat", "essentials", "discovery", "genreradio", "artistradio", "dailymix", "wrapped",
        "loved", "decade", "neverplayed", "blend", "surprise",
    ])
    func defaultContrast(kind: String) throws {
        let mix = try #require(ServerMix(comment: comment(kind, kind)))
        #expect(mix.tint.contrastWithWhite >= ServerMix.Tint.minimumContrast)
    }

    @Test("The vivid tint keeps the hue and is equally strong for every mix", arguments: ["26305E", "7A5A1E", "7A2F3D"])
    func vivid(hex: String) throws {
        let tint = try #require(ServerMix.Tint(hex: hex))
        let vivid = tint.vivid
        #expect(abs(max(vivid.red, vivid.green, vivid.blue) - 0.85) < 0.001)
        #expect(abs(vivid.red / vivid.blue - tint.red / tint.blue) < 0.001)
        #expect(abs(vivid.green / vivid.blue - tint.green / tint.blue) < 0.001)
    }

    // MARK: - ListenBrainz

    @Test("Playlists from the ListenBrainz importer are mixes", arguments: [importedComment, generatedComment])
    func listenBrainz(comment: String) throws {
        let mix = try #require(ServerMix(comment: comment))
        #expect(mix.isListenBrainz)
        #expect(mix.tint.contrastWithWhite >= ServerMix.Tint.minimumContrast)
        #expect(Calendar.current.isDate(mix.date, inSameDayAs: try date(hour: 11)))
    }

    @Test("Similar comments are not ListenBrainz imports", arguments: [
        "Imported from playlist https://listenbrainz.org/playlist/1", "Imported from playlist Summer\nUpdated on: 2026-12-22T10:05:12Z",
        "Imported from playlist https://listenbrainz.org/playlist/1\nUpdated on: yesterday", "Jams generated on my old laptop",
        "Jams generated on Tue, 42 Dec 2026 08:14:03 CET with 9 recommendations generated on Mon", "Updated on: 2026-12-22T10:05:12Z",
    ])
    func notListenBrainz(comment: String) {
        #expect(ServerMix(comment: comment) == nil)
    }

    @Test("ListenBrainz playlists follow the daily mixes and leave the other titles alone")
    func listenBrainzOnShelf() throws {
        let playlists = [
            playlist("Mix · On Repeat", comment("onrepeat", "onrepeat")), playlist("My Jams", generatedComment),
            playlist("ListenBrainz Weekly Exploration", importedComment),
            playlist("Mix · Daily Mix 1", comment("dailymix", "dailymix-1")),
        ]
        let entries = MixShelf.arrange(playlists, at: try date(hour: 8))
        #expect(entries.map(\.title) == ["Daily Mix 1", "Weekly Exploration", "My Jams", "On Repeat"])
    }

    // MARK: - Shelf

    @Test("The mix for the time of day comes first, chosen playlists next, numbers in order")
    func order() throws {
        let playlists = [
            playlist("Hand-made"), playlist("Imported"),
            playlist("Mix · Daily Mix 10", comment("dailymix", "dailymix-10")),
            playlist("Mix · Daily Mix 2", comment("dailymix", "dailymix-2")),
            playlist("Mix · Evening", comment("timeofday", "evening")),
            playlist("Mix · Morning", comment("timeofday", "morning")),
        ]
        let morning = MixShelf.arrange(playlists, chosen: ["Imported"], at: try date(hour: 8))
        #expect(morning.map(\.title) == ["Morning", "Imported", "Daily Mix 2", "Daily Mix 10", "Evening"])
        let evening = MixShelf.arrange(playlists, at: try date(hour: 20))
        #expect(evening.map(\.title) == ["Evening", "Daily Mix 2", "Daily Mix 10", "Morning"])
    }

    @Test("The featured mix follows the time of day, else the first mix of the shelf")
    func featured() throws {
        let daily = playlist("Mix · Daily Mix 1", comment("dailymix", "dailymix-1"))
        let playlists = [
            playlist("Hand-made"), daily, playlist("Mix · Evening", comment("timeofday", "evening")),
            playlist("Mix · Morning", comment("timeofday", "morning")),
        ]
        #expect(MixShelf.featured(playlists, at: try date(hour: 8))?.title == "Morning")
        #expect(MixShelf.featured(playlists, at: try date(hour: 20))?.title == "Evening")
        #expect(MixShelf.featured(playlists, at: try date(hour: 2))?.title == "Daily Mix 1")
        #expect(MixShelf.featured([playlist("Hand-made")], at: try date(hour: 8)) == nil)
    }

    @Test("Hand-made playlists never reach the shelf, whatever their name")
    func handMade() {
        #expect(MixShelf.arrange([playlist("Mix · Morning"), playlist("🟠 Evening")]).isEmpty)
    }

    @Test("Mixes of one kind keep their full names")
    func namesWithoutPrefix() throws {
        let playlists = [
            playlist("Daily Mix 1", comment("dailymix", "dailymix-1")), playlist("Daily Mix 2", comment("dailymix", "dailymix-2")),
        ]
        #expect(MixShelf.arrange(playlists, at: try date(hour: 8)).map(\.title) == ["Daily Mix 1", "Daily Mix 2"])
    }

    @Test("Time slots change at 5, 11, 17 and 23", arguments: [
        (4, "night"), (5, "morning"), (10, "morning"), (11, "afternoon"), (17, "evening"), (22, "evening"), (23, "night"),
    ])
    func timeSlots(hour: Int, slot: String) throws {
        #expect(MixShelf.timeSlot(at: try date(hour: hour)) == slot)
    }

    @Test("Freshness counts calendar days")
    func freshness() throws {
        let mix = try #require(ServerMix(comment: comment("onrepeat", "onrepeat")))
        let today = mix.freshness(on: try date(hour: 23))
        #expect(mix.freshness(on: try date(day: 21, hour: 23)) == today)
        let yesterday = mix.freshness(on: try date(day: 23, hour: 1))
        #expect(yesterday != today)
        #expect(mix.freshness(on: try date(day: 24, hour: 1)) != yesterday)
    }
}
