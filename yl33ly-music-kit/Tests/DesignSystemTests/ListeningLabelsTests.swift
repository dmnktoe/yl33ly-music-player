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
        #expect(Formats.durationParts(seconds: 0).map(number) == ["0"])
        #expect(Formats.durationParts(seconds: 29).map(number) == ["0"])
        #expect(Formats.durationParts(seconds: 30).map(number) == ["1"])
        #expect(Formats.durationParts(seconds: 59 * 60).map(number) == ["59"])
        #expect(Formats.durationParts(seconds: 3600).map(number) == ["1", "0"])
        #expect(Formats.durationParts(seconds: 26 * 3600 + 125).map(number) == ["26", "2"])
        #expect(Formats.durationParts(seconds: 3600 - 20).map(number) == ["1", "0"])
        let compact = Formats.durationParts(seconds: 26 * 3600 + 125, isCompact: true)
        #expect(compact.map(number) == ["26", "2"])
        #expect(compact.joined().count < Formats.durationParts(seconds: 26 * 3600 + 125).joined().count)
    }

    @Test("Short durations leave out the minutes of a full hour")
    func shortDuration() {
        #expect(number(Formats.shortDuration(seconds: 0)) == "0")
        #expect(number(Formats.shortDuration(seconds: 3 * 3600)) == "3")
        #expect(Formats.shortDuration(seconds: 3 * 3600 + 60).split(separator: " ").map { number(String($0)) } == ["3", "1"])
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
        let marks: [ListeningHeadlinePiece.Content] = [.time, .cover, .artist, .track]
        #expect(ListeningLabels.headline(namesLeaders: false).map(\.content).filter(marks.contains) == [.time, .cover])
        #expect(ListeningLabels.headline(namesLeaders: true).map(\.content).filter(marks.contains) == marks)
    }

    @Test("Shuffling always lands on a different entry when there is one")
    func another() {
        #expect(ListeningLabels.another(than: 0, of: 0) == 0)
        #expect(ListeningLabels.another(than: 0, of: 1) == 0)
        for current in 0..<5 {
            for _ in 0..<50 {
                let next = ListeningLabels.another(than: current, of: 5)
                #expect(next != current)
                #expect((0..<5).contains(next))
            }
        }
    }

    @Test("The timeline names the average and how it compares with the time before")
    func summary() {
        var stats = ListeningStats()
        #expect(ListeningLabels.summary(stats) == nil)
        stats.previousSeconds = 100
        stats.seconds = 200
        #expect(ListeningLabels.summary(stats) == ListeningLabels.trend(stats)?.text)
        stats.timeline = [ListeningStats.Bucket(start: Date(timeIntervalSince1970: 0), plays: 1, seconds: 200)]
        #expect(ListeningLabels.summary(stats)?.contains(" · ") == true)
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

    @Test("The digits of the listening time roll up to their value and stop together")
    func reel() {
        let parts = ["18 hours", "7 minutes"]
        #expect(ListeningLabels.reel(parts, stepsLeft: 0) == parts)
        #expect(ListeningLabels.reel(parts, stepsLeft: 5) == ["63 hours", "2 minutes"])
        #expect(ListeningLabels.reel(parts, stepsLeft: 1) == ["07 hours", "6 minutes"])
    }

    private func number(_ part: String) -> String {
        part.filter(\.isNumber)
    }
}
