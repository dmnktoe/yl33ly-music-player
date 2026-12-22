import Foundation
import LibraryStore
import NavidromeKit
import Observation
import OSLog

extension ReplayPeriod {
    public func title(calendar: Calendar = .current) -> String {
        switch self {
        case .allTime: String(localized: "All Time")
        case .month: interval(in: calendar)?.start.formatted(.dateTime.month(.wide).year()) ?? ""
        case .year(let year): String(year)
        }
    }
}

@Observable
public final class ReplayModel {
    private static let log = Logger(subsystem: AppProfile.bundleID, category: "Replay")

    public nonisolated static var title: String { String(localized: "Music Replay") }
    public nonisolated static let systemImage = "chart.bar.xaxis"

    public var period = ReplayPeriod.allTime
    public private(set) var periods: [ReplayPeriod] = [.allTime]
    public private(set) var replay: Replay?
    public private(set) var start: Date?
    public private(set) var refreshes = 0

    private let client: SubsonicClient
    private let content: LibraryContent
    private let history: PlayHistory

    public init(session: AppModel.Session) {
        client = session.client
        content = session.content
        history = session.playback.history
    }

    public var note: String {
        guard period != .allTime, let start else { return String(localized: "Based on the play counts in your library.") }
        let date = start.formatted(date: .long, time: .omitted)
        return String(localized: "Based on songs played since \(date). Earlier plays aren’t recorded.")
    }

    public func refresh() async {
        guard AppProfile.demoTrackCount == nil else { return }
        do {
            try await history.refresh(using: client)
            guard !Task.isCancelled else { return }
            refreshes += 1
        } catch is CancellationError {
        } catch {
            Self.log.info("Play history not loaded: \(String(describing: error), privacy: .private)")
        }
    }

    public func update() async {
        guard content.isLoaded else { return }
        let calendar = Calendar.current
        let snapshot = await history.snapshot
        let result: Replay
        if let interval = period.interval(in: calendar) {
            result = await Replay.during(interval, plays: snapshot.plays, tracks: content.tracks, covers: content.artistCovers)
        } else {
            result = await Replay.allTime(tracks: content.tracks, covers: content.artistCovers)
        }
        guard !Task.isCancelled else { return }
        periods = ReplayPeriod.available(since: snapshot.start, now: Date(), calendar: calendar)
        start = snapshot.start
        replay = result
    }
}
