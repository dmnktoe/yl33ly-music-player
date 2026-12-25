import Foundation
import LibraryStore
import Testing
@testable import DesignSystem

@Suite("Listening statistics labels")
struct ListeningLabelsTests {
    private func summary(seconds: Int, previous: Int?) -> ListeningStats {
        var stats = ListeningStats()
        stats.seconds = seconds
        stats.previousSeconds = previous
        return stats
    }

    @Test("Listening time splits into hours and minutes, rounded to the minute")
    func durationParts() {
        #expect(Formats.durationParts(seconds: 0).map(\.value) == ["0"])
        #expect(Formats.durationParts(seconds: 29).map(\.value) == ["0"])
        #expect(Formats.durationParts(seconds: 30).map(\.value) == ["1"])
        #expect(Formats.durationParts(seconds: 59 * 60).map(\.value) == ["59"])
        #expect(Formats.durationParts(seconds: 3600).map(\.value) == ["1", "0"])
        #expect(Formats.durationParts(seconds: 26 * 3600 + 125).map(\.value) == ["26", "2"])
        #expect(Formats.durationParts(seconds: 3600 - 20).map(\.value) == ["1", "0"])
    }

    @Test("The trend compares with the period before")
    func trend() {
        #expect(ListeningLabels.trend(summary(seconds: 150, previous: 100))?.direction == .up)
        #expect(ListeningLabels.trend(summary(seconds: 50, previous: 100))?.direction == .down)
        #expect(ListeningLabels.trend(summary(seconds: 100, previous: 100))?.direction == .level)
        #expect(ListeningLabels.trend(summary(seconds: 100, previous: 0)) == nil)
    }

    @Test("All time has no period before and names its first month instead")
    func start() {
        var stats = summary(seconds: 100, previous: nil)
        #expect(ListeningLabels.trend(stats) == nil)
        stats.timeline = [ListeningStats.Bucket(start: Date(timeIntervalSince1970: 1_765_000_000), plays: 1, seconds: 100)]
        #expect(ListeningLabels.trend(stats)?.direction == .start)
    }

    @Test("The headline follows the word order of its translation and keeps punctuation attached")
    func headline() {
        let time = String(ListeningLabels.timeMark)
        let cover = String(ListeningLabels.coverMark)
        #expect(
            ListeningLabels.headline(from: "\(time) with \(cover) on repeat.") == [
                ListeningHeadlinePiece(.time),
                ListeningHeadlinePiece(.word("with")),
                ListeningHeadlinePiece(.cover),
                ListeningHeadlinePiece(.word("on")),
                ListeningHeadlinePiece(.word("repeat.")),
            ]
        )
        #expect(
            ListeningLabels.headline(from: " \(cover)  on repeat: \(time).") == [
                ListeningHeadlinePiece(.cover),
                ListeningHeadlinePiece(.word("on")),
                ListeningHeadlinePiece(.word("repeat:")),
                ListeningHeadlinePiece(.time),
                ListeningHeadlinePiece(.word("."), isAttached: true),
            ]
        )
        #expect(ListeningLabels.headline(from: "\(time)\(cover)").map(\.isAttached) == [false, true])
        #expect(ListeningLabels.headline().map(\.content).filter { $0 == .time || $0 == .cover }.count == 2)
    }

    @Test("The caption under the headline names the album, its artist and its plays")
    func albumCaption() {
        let album = ListeningStats.Leader(id: "1", name: "Blue Train", detail: "John Coltrane", plays: 12)
        #expect(ListeningLabels.caption(for: album).hasPrefix("Blue Train · John Coltrane · "))
        #expect(ListeningLabels.caption(for: ListeningStats.Leader(id: "2", name: "Solo", plays: 1)).components(separatedBy: " · ").count == 2)
    }

    @Test("Averages and streaks appear only when there is something to say")
    func optionalLabels() {
        var stats = ListeningStats()
        #expect(ListeningLabels.average(stats) == nil)
        #expect(ListeningLabels.playsPerDay(stats) == nil)
        #expect(ListeningLabels.streak(stats) == nil)
        #expect(ListeningLabels.busiest(stats) == nil)
        stats.longestStreak = 1
        #expect(ListeningLabels.streak(stats) == nil)
        stats.longestStreak = 2
        stats.plays = 6
        stats.activeDays = 2
        stats.hours[3][20] = 4
        #expect(ListeningLabels.streak(stats) != nil)
        #expect(ListeningLabels.playsPerDay(stats)?.contains("3") == true)
        #expect(ListeningLabels.busiest(stats) != nil)
    }
}
