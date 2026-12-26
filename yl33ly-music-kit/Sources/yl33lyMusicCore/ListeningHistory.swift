import Foundation
import LibraryStore
import NavidromeKit
import Observation
import OSLog

@Observable
public final class ListeningHistory {
    public enum Status: Equatable {
        case idle
        case loading
        case ready
        case unsupported
        case failed(String)
    }

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "ListeningHistory")
    private static let lateArrivals: TimeInterval = 30 * 24 * 60 * 60
    private static let refreshInterval: TimeInterval = 60

    public private(set) var status = Status.idle
    public private(set) var stats = ListeningStats()
    public private(set) var period = ListeningPeriod.month
    public private(set) var isRefreshing = false

    private let client: SubsonicClient
    private let content: LibraryContent
    @ObservationIgnored private var records: [PlayRecord] = []
    @ObservationIgnored private var known = Set<Int64>()
    @ObservationIgnored private var newest: Date?
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var lastRefresh: Date?

    init(client: SubsonicClient, content: LibraryContent) {
        self.client = client
        self.content = content
    }

    public func show(_ period: ListeningPeriod) async {
        self.period = period
        await summarize()
    }

    public func refresh(force: Bool = false) async {
        guard status != .unsupported else { return }
        if !force, status == .ready, let lastRefresh, Date().timeIntervalSince(lastRefresh) < Self.refreshInterval { return }
        generation += 1
        let run = generation
        if records.isEmpty { status = .loading }
        isRefreshing = true
        defer { if run == generation { isRefreshing = false } }
        do {
            let fetched = try await client.playHistory(since: newest?.addingTimeInterval(-Self.lateArrivals))
            for record in fetched where known.insert(record.id).inserted {
                records.append(record)
                newest = max(newest ?? record.playedAt, record.playedAt)
            }
            await summarize()
            status = .ready
            lastRefresh = Date()
        } catch is CancellationError {
            if run == generation, status == .loading { status = .idle }
        } catch PlayHistoryError.insecureConnection {
            Self.log.info("Play history needs a protected connection")
            status = .failed(String(localized: "Statistics need a server address with https, because reading them sends your password to the server."))
        } catch let error as PlayHistoryError {
            Self.log.info("Play history unavailable: \(String(describing: error), privacy: .public)")
            status = .unsupported
        } catch {
            Self.log.error("Play history not loaded: \(String(describing: error), privacy: .private)")
            if records.isEmpty { status = .failed(error.localizedDescription) }
        }
    }

    private func summarize() async {
        let period = period
        let summary = await Self.summary(of: records, tracks: content.tracks, period: period)
        guard period == self.period else { return }
        stats = summary
    }

    @concurrent
    private nonisolated static func summary(
        of records: [PlayRecord], tracks: [TrackRow], period: ListeningPeriod
    ) async -> ListeningStats {
        ListeningStats.make(from: records, tracks: tracks, period: period)
    }
}
