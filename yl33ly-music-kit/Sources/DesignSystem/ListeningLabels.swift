import Foundation
import LibraryStore

public struct ListeningTrend: Sendable, Equatable {
    public enum Direction: Sendable, Equatable {
        case up
        case down
        case level
        case start
    }

    public var direction: Direction
    public var text: String

    public init(direction: Direction, text: String) {
        self.direction = direction
        self.text = text
    }
}

public struct ListeningHeadlinePiece: Sendable, Equatable {
    public enum Content: Sendable, Equatable {
        case word(String)
        case time
        case cover
        case artist
        case track
    }

    public var content: Content
    public var isAttached: Bool

    public init(_ content: Content, isAttached: Bool = false) {
        self.content = content
        self.isAttached = isAttached
    }
}

public enum ListeningLabels {
    public static func title(_ period: ListeningPeriod) -> String {
        switch period {
        case .week: String(localized: "7 Days", bundle: .module)
        case .month: String(localized: "30 Days", bundle: .module)
        case .year: String(localized: "12 Months", bundle: .module)
        case .all: String(localized: "All Time", bundle: .module)
        }
    }

    public static func trend(_ stats: ListeningStats) -> ListeningTrend? {
        guard let previous = stats.previousSeconds else {
            guard let start = stats.timeline.first?.start else { return nil }
            let month = start.formatted(.dateTime.month(.wide).year())
            return ListeningTrend(direction: .start, text: String(localized: "Since \(month)", bundle: .module))
        }
        guard previous > 0 else { return nil }
        let change = Double(stats.seconds - previous) / Double(previous)
        let share = abs(change).formatted(.percent.precision(.fractionLength(0)))
        if change >= noticeableChange {
            return ListeningTrend(direction: .up, text: String(localized: "\(share) more than before", bundle: .module))
        }
        if change <= -noticeableChange {
            return ListeningTrend(direction: .down, text: String(localized: "\(share) less than before", bundle: .module))
        }
        return ListeningTrend(direction: .level, text: String(localized: "As much as before", bundle: .module))
    }

    public static func average(_ stats: ListeningStats) -> String? {
        guard !stats.timeline.isEmpty, stats.seconds > 0 else { return nil }
        let time = Formats.totalDuration(seconds: stats.seconds / stats.timeline.count)
        switch stats.granularity {
        case .day: return String(localized: "\(time) a day", bundle: .module)
        case .month: return String(localized: "\(time) a month", bundle: .module)
        }
    }

    static func summary(_ stats: ListeningStats) -> String? {
        let parts = [average(stats), trend(stats)?.text].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public static func playsPerDay(_ stats: ListeningStats) -> String? {
        guard stats.activeDays > 0 else { return nil }
        let plays = (stats.plays / stats.activeDays).formatted()
        return String(localized: "\(plays) a day", bundle: .module)
    }

    public static func streak(_ stats: ListeningStats) -> String? {
        guard stats.longestStreak > 1 else { return nil }
        return String(localized: "Longest streak: \(stats.longestStreak.formatted()) days", bundle: .module)
    }

    public static func busiest(_ stats: ListeningStats, calendar: Calendar = .current) -> String? {
        let peak = stats.busiestHour
        guard peak > 0 else { return nil }
        for day in stats.hours.indices {
            guard let hour = stats.hours[day].firstIndex(of: peak) else { continue }
            let name = weekday(day, symbols: calendar.weekdaySymbols, calendar: calendar)
            return String(localized: "Most plays: \(name), \(time(hour, calendar: calendar))", bundle: .module)
        }
        return nil
    }

    static func headline(namesLeaders: Bool) -> [ListeningHeadlinePiece] {
        guard namesLeaders else {
            return headline(
                from: String(
                    localized: "\(String(timeMark)) with \(String(coverMark)) on repeat.", bundle: .module,
                    comment: "A headline. The first placeholder is a listening time such as 4 hours 12 minutes, the second is an album cover."
                )
            )
        }
        return headline(
            from: String(
                localized: """
                \(String(timeMark)) with \(String(coverMark)), \(String(artistMark)) and \(String(trackMark)) on repeat.
                """, bundle: .module,
                comment: "A headline. The first placeholder is a listening time such as 4 hours 12 minutes, the second is an album cover, the third is the name of the most played artist, the fourth is the title of the most played song."
            )
        )
    }

    static func headline(from sentence: String) -> [ListeningHeadlinePiece] {
        var pieces: [ListeningHeadlinePiece] = []
        var word = ""
        var wordFollowsSpace = true
        var followsSpace = true
        for character in sentence {
            let mark: ListeningHeadlinePiece.Content? = switch character {
            case timeMark: .time
            case coverMark: .cover
            case artistMark: .artist
            case trackMark: .track
            default: nil
            }
            if mark == nil, !character.isWhitespace {
                if word.isEmpty {
                    wordFollowsSpace = followsSpace
                }
                word.append(character)
                followsSpace = false
                continue
            }
            if !word.isEmpty {
                pieces.append(ListeningHeadlinePiece(.word(word), isAttached: !wordFollowsSpace))
                word = ""
            }
            if let mark {
                pieces.append(ListeningHeadlinePiece(mark, isAttached: !followsSpace))
            }
            followsSpace = mark == nil
        }
        if !word.isEmpty {
            pieces.append(ListeningHeadlinePiece(.word(word), isAttached: !wordFollowsSpace))
        }
        return pieces
    }

    static func reel(_ parts: [String], stepsLeft: Int) -> [String] {
        parts.map { part in
            String(part.map { character in
                guard character.isASCIIDigit, let digit = character.wholeNumberValue else { return character }
                return Character(String((digit + 10 - stepsLeft % 10) % 10))
            })
        }
    }

    static func another(than current: Int, of count: Int) -> Int {
        guard count > 1 else { return 0 }
        return (current + Int.random(in: 1..<count)) % count
    }

    static func caption(for bucket: ListeningStats.Bucket, granularity: ListeningStats.Granularity) -> String {
        let date = switch granularity {
        case .day: bucket.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        case .month: bucket.start.formatted(.dateTime.month(.wide).year())
        }
        return "\(date) · \(Formats.totalDuration(seconds: bucket.seconds))"
    }

    static func weekday(_ index: Int, symbols: [String], calendar: Calendar) -> String {
        symbols.isEmpty ? "" : symbols[(index + calendar.firstWeekday - 1) % symbols.count]
    }

    static func time(_ hour: Int, calendar: Calendar) -> String {
        let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour())
    }

    static let timeMark: Character = "\u{E000}"
    static let coverMark: Character = "\u{E001}"
    static let artistMark: Character = "\u{E002}"
    static let trackMark: Character = "\u{E003}"
    private static let noticeableChange = 0.005
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
