#if os(macOS)
import Charts
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct StatisticsView: View {
    let session: AppModel.Session
    let pages: LibraryPageStack

    @AppStorage(SettingsKey.statisticsPeriod, store: AppProfile.defaults) private var period = ListeningPeriod.month

    private var history: ListeningHistory { session.listening }
    private var isReady: Bool { history.status == .ready && session.content.isLoaded }

    var body: some View {
        VStack(spacing: 0) {
            LibraryScrollView {
                VStack(alignment: .leading, spacing: PageHeadline.contentGap) {
                    header
                    if isReady, !history.stats.isEmpty {
                        content(history.stats)
                    }
                }
                .padding(PageHeadline.pageInset)
            }
            .overlay { placeholder }
            StatusBar(text: status)
        }
        .task(id: Inputs(period: period, revision: session.content.revision)) { await history.show(period) }
        .task { await history.refresh() }
    }

    private struct Inputs: Hashable {
        let period: ListeningPeriod
        let revision: Int
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: Spacing.m) {
            PageHeadline(title: String(localized: "Statistics"))
            if history.isRefreshing, history.status == .ready {
                ProgressView()
                    .controlSize(.small)
            }
            Picker("Period", selection: $period) {
                ForEach(ListeningPeriod.allCases) { period in
                    Text(period.title).tag(period)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }

    private var status: String {
        guard isReady, !history.stats.isEmpty else { return String(localized: "Statistics") }
        let stats = history.stats
        return [
            Formats.count(stats.plays, one: String(localized: "play"), many: String(localized: "plays")),
            Formats.totalDuration(seconds: stats.seconds),
        ].joined(separator: ", ")
    }

    // MARK: - Content

    @ViewBuilder
    private func content(_ stats: ListeningStats) -> some View {
        tiles(stats)
        StatisticsSection(title: String(localized: "Listening Time")) {
            ListeningTimeline(stats: stats)
        }
        TopArtistsPanel(
            entries: stats.artists.map { artist in
                TopArtistsPanel.Entry(id: artist.id, name: artist.name, detail: Formats.totalDuration(seconds: artist.seconds))
            },
            session: session
        ) { pages.open(.artist($0)) }
        LazyVGrid(columns: Self.columns, alignment: .leading, spacing: PageHeadline.contentGap) {
            StatisticsSection(title: String(localized: "Top Songs")) {
                ranking(stats.tracks, clicks: Self.playClicks) { index in
                    session.playback.play(trackIDs: stats.tracks.map(\.id), startAt: index)
                }
            }
            StatisticsSection(title: String(localized: "Top Albums")) {
                ranking(stats.albums) { index in
                    pages.open(.album(stats.albums[index].id))
                }
            }
            StatisticsSection(title: String(localized: "Genres")) {
                GenreBars(genres: stats.genres) { pages.open(.genre($0)) }
            }
            StatisticsSection(title: String(localized: "When You Listen")) {
                ListeningClock(hours: stats.hours, peak: stats.busiestHour)
            }
        }
    }

    private static let columns = [
        GridItem(.flexible(), spacing: Spacing.xl, alignment: .top),
        GridItem(.flexible(), spacing: Spacing.xl, alignment: .top),
    ]

    private func tiles(_ stats: ListeningStats) -> some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            StatisticsTile(
                title: String(localized: "Listening Time"),
                value: Formats.totalDuration(seconds: stats.seconds),
                detail: comparison(stats)
            )
            StatisticsTile(
                title: String(localized: "Plays"),
                value: stats.plays.formatted(),
                detail: Formats.songCount(stats.trackCount)
            )
            StatisticsTile(
                title: String(localized: "Artists"),
                value: stats.artistCount.formatted(),
                detail: stats.artists.first?.name
            )
            StatisticsTile(
                title: String(localized: "Days With Music"),
                value: stats.activeDays.formatted(),
                detail: stats.longestStreak > 1
                    ? String(localized: "Longest streak: \(stats.longestStreak.formatted()) days")
                    : nil
            )
        }
    }

    private func comparison(_ stats: ListeningStats) -> String? {
        guard let previous = stats.previousSeconds else {
            guard let start = stats.timeline.first?.start else { return nil }
            return String(localized: "Since \(start.formatted(.dateTime.month(.wide).year()))")
        }
        guard previous > 0 else { return nil }
        let change = Double(stats.seconds - previous) / Double(previous)
        let share = abs(change).formatted(.percent.precision(.fractionLength(0)))
        if change >= Self.noticeableChange { return String(localized: "\(share) more than before") }
        if change <= -Self.noticeableChange { return String(localized: "\(share) less than before") }
        return String(localized: "As much as before")
    }

    private static let noticeableChange = 0.005

    private func ranking(_ leaders: [ListeningStats.Leader], clicks: Int = 1, open: @escaping (Int) -> Void) -> some View {
        VStack(spacing: Spacing.xxs) {
            ForEach(leaders.indices, id: \.self) { index in
                RankedRow(rank: index + 1, leader: leaders[index], covers: session.covers)
                    .onTapGesture(count: clicks) { open(index) }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { open(index) }
            }
        }
    }

    private static let playClicks = 2

    // MARK: - Placeholder

    @ViewBuilder
    private var placeholder: some View {
        switch history.status {
        case .idle, .loading:
            ProgressView()
        case .unsupported:
            ContentUnavailableView {
                Label("Statistics Unavailable", systemImage: Self.systemImage)
            } description: {
                Text("Statistics need Navidrome 0.64 or later and an account that signs in with a password.")
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("Statistics Unavailable", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") {
                    Task { await history.refresh() }
                }
            }
        case .ready:
            if !isReady {
                ProgressView()
            } else if history.stats.isEmpty {
                ContentUnavailableView {
                    Label("Nothing Played Yet", systemImage: Self.systemImage)
                } description: {
                    Text("What you play in this period shows up here.")
                }
            }
        }
    }

    static let systemImage = "chart.bar.xaxis"
}

extension ListeningPeriod {
    var title: String {
        switch self {
        case .week: String(localized: "7 Days")
        case .month: String(localized: "30 Days")
        case .year: String(localized: "12 Months")
        case .all: String(localized: "All Time")
        }
    }
}

// MARK: - Building Blocks

private struct StatisticsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct StatisticsTile: View {
    let title: String
    let value: String
    let detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(verbatim: value)
                .font(.title2.weight(.semibold))
                .monospacedDigit()
                .minimumScaleFactor(Self.shrink)
            Text(verbatim: detail ?? " ")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .padding(Spacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quinary, in: .rect(cornerRadius: Radius.tile))
        .accessibilityElement(children: .combine)
    }

    private static let shrink: CGFloat = 0.6
}

private struct RankedRow: View {
    let rank: Int
    let leader: ListeningStats.Leader
    let covers: CoverArtCache

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(.callout.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: Self.rankWidth)
            CoverView(id: leader.coverArt, size: .thumbnail, covers: covers)
                .frame(width: CoverMetric.row, height: CoverMetric.row)
                .clipShape(.rect(cornerRadius: Radius.thumbnail))
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: leader.name)
                Text(verbatim: leader.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            Text(verbatim: Formats.count(leader.plays, one: String(localized: "play"), many: String(localized: "plays")))
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .layoutPriority(1)
        }
        .padding(.vertical, Spacing.xs)
        .padding(.horizontal, Spacing.s)
        .background(isHovered ? Palette.hoverFill : .clear, in: .rect(cornerRadius: Radius.thumbnail))
        .contentShape(.rect)
        .onHover { isHovered = $0 }
    }

    private static let rankWidth: CGFloat = 18
}

private struct GenreBars: View {
    let genres: [ListeningStats.Leader]
    let open: (String) -> Void

    var body: some View {
        let longest = max(genres.map(\.seconds).max() ?? 0, 1)
        VStack(alignment: .leading, spacing: Spacing.m) {
            ForEach(genres) { genre in
                Button {
                    open(genre.id)
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        HStack(spacing: Spacing.s) {
                            Text(verbatim: genre.name)
                            Spacer(minLength: Spacing.s)
                            Text(verbatim: Formats.totalDuration(seconds: genre.seconds))
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .layoutPriority(1)
                        }
                        .lineLimit(1)
                        GeometryReader { proxy in
                            Capsule()
                                .fill(.quinary)
                            Capsule()
                                .fill(Palette.accent)
                                .frame(width: proxy.size.width * CGFloat(genre.seconds) / CGFloat(longest))
                        }
                        .frame(height: Self.thickness)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private static let thickness: CGFloat = 6
}

private struct ListeningTimeline: View {
    let stats: ListeningStats

    var body: some View {
        let usesHours = (stats.timeline.map(\.seconds).max() ?? 0) >= Self.hourThreshold
        let divisor = usesHours ? Self.secondsPerHour : Self.secondsPerMinute
        let unit: Calendar.Component = stats.granularity == .day ? .day : .month
        Chart(stats.timeline) { bucket in
            BarMark(
                x: .value(String(localized: "Date"), bucket.start, unit: unit),
                y: .value(String(localized: "Listening Time"), Double(bucket.seconds) / divisor)
            )
            .foregroundStyle(Palette.accent)
            .cornerRadius(Spacing.xxs)
            .accessibilityValue(Formats.totalDuration(seconds: bucket.seconds))
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: Self.gridLines)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(verbatim: Self.label(seconds: amount * divisor))
                    }
                }
            }
        }
        .frame(height: Self.height)
    }

    private static func label(seconds: Double) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }

    private static let hourThreshold = 2 * 3600
    private static let secondsPerHour: Double = 3600
    private static let secondsPerMinute: Double = 60
    private static let gridLines = 4
    private static let height: CGFloat = 180
}

private struct ListeningClock: View {
    let hours: [[Int]]
    let peak: Int

    var body: some View {
        let calendar = Calendar.current
        VStack(alignment: .leading, spacing: Spacing.s) {
            Grid(horizontalSpacing: Spacing.xxs, verticalSpacing: Spacing.xxs) {
                ForEach(hours.indices, id: \.self) { day in
                    GridRow {
                        Text(verbatim: Self.weekday(day, calendar: calendar, symbols: calendar.shortWeekdaySymbols))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .gridColumnAlignment(.leading)
                        ForEach(hours[day].indices, id: \.self) { hour in
                            RoundedRectangle(cornerRadius: Spacing.xxs)
                                .fill(fill(hours[day][hour]))
                                .frame(height: Self.cell)
                        }
                    }
                }
                GridRow {
                    Color.clear
                        .gridCellUnsizedAxes([.horizontal, .vertical])
                    ForEach(Self.labelledHours, id: \.self) { hour in
                        Text(verbatim: Self.time(hour, calendar: calendar))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .gridCellColumns(Self.labelStep)
                    }
                }
            }
            .accessibilityHidden(true)
            if let busiest {
                let day = Self.weekday(busiest.day, calendar: calendar, symbols: calendar.weekdaySymbols)
                Text("Most plays: \(day), \(Self.time(busiest.hour, calendar: calendar))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var busiest: (day: Int, hour: Int)? {
        guard peak > 0 else { return nil }
        for day in hours.indices {
            if let hour = hours[day].firstIndex(of: peak) { return (day, hour) }
        }
        return nil
    }

    private func fill(_ plays: Int) -> AnyShapeStyle {
        guard plays > 0, peak > 0 else { return AnyShapeStyle(.quinary) }
        let share = Double(plays) / Double(peak)
        return AnyShapeStyle(Palette.accent.opacity(Self.faintest + (1 - Self.faintest) * share))
    }

    private static func weekday(_ index: Int, calendar: Calendar, symbols: [String]) -> String {
        symbols.isEmpty ? "" : symbols[(index + calendar.firstWeekday - 1) % symbols.count]
    }

    private static func time(_ hour: Int, calendar: Calendar) -> String {
        let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour())
    }

    private static let labelStep = 6
    private static let labelledHours = Array(stride(from: 0, to: ListeningStats.hoursPerDay, by: labelStep))
    private static let cell: CGFloat = 14
    private static let faintest = 0.25
}
#endif
