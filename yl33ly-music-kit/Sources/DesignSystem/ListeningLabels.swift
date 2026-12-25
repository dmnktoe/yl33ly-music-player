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

    public var systemImage: String {
        switch direction {
        case .up: "arrow.up.right"
        case .down: "arrow.down.right"
        case .level: "equal"
        case .start: "calendar"
        }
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

    private static let noticeableChange = 0.005
}
