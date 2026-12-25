import Charts
import LibraryStore
import SwiftUI
import Tokens

// MARK: - Card

public struct ListeningCard<Content: View>: View {
    let title: String
    let detail: String?
    let content: Content

    public init(title: String, detail: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.detail = detail
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                Text(verbatim: title)
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.s)
                if let detail {
                    Text(verbatim: detail)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            content
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quinary, in: .rect(cornerRadius: Radius.artwork))
    }
}

// MARK: - Hero

public struct ListeningHero: View {
    let stats: ListeningStats
    let covers: CoverArtCache
    let textSize: CGFloat

    @State private var turn = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(stats: ListeningStats, covers: CoverArtCache, textSize: CGFloat) {
        self.stats = stats
        self.covers = covers
        self.textSize = textSize
    }

    private var shown: Int { stats.albums.indices.contains(turn) ? turn : 0 }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            headline
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if stats.albums.indices.contains(shown) {
                    Text(verbatim: ListeningLabels.caption(for: stats.albums[shown]))
                        .contentTransition(.opacity)
                        .accessibilityHidden(true)
                }
                if let trend = ListeningLabels.trend(stats) {
                    Label(trend.text, systemImage: trend.systemImage)
                }
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { backdrop }
        .clipShape(.rect(cornerRadius: Radius.artwork))
        .animation(Motion.standard, value: stats.seconds)
        .task(id: reduceMotion ? [] : stats.albums.map(\.id)) {
            turn = 0
            guard !reduceMotion, stats.albums.count > 1 else { return }
            while true {
                try? await Task.sleep(for: Self.dwell)
                guard !Task.isCancelled else { return }
                withAnimation(Motion.standard) {
                    turn = (turn + 1) % stats.albums.count
                }
            }
        }
    }

    private var headline: some View {
        SentenceFlow(spacing: textSize * Self.wordGap, lineSpacing: -textSize * Self.lineOverlap) {
            ForEach(Array(ListeningLabels.headline().enumerated()), id: \.offset) { _, piece in
                switch piece.content {
                case .word(let word):
                    Text(verbatim: word)
                        .foregroundStyle(.secondary)
                        .sentenceAttached(piece.isAttached)
                case .time:
                    ForEach(Array(Formats.durationParts(seconds: stats.seconds).enumerated()), id: \.element.unit) { index, part in
                        Text(verbatim: "\(part.value) \(part.unit)")
                            .contentTransition(.numericText())
                            .sentenceAttached(index == 0 && piece.isAttached)
                    }
                case .cover:
                    chip
                        .sentenceAttached(piece.isAttached)
                }
            }
        }
        .font(.system(size: textSize, weight: .bold))
        .tracking(-textSize * Self.tightening)
        .lineLimit(1)
        .minimumScaleFactor(Self.shrink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Listening Time", bundle: .module))
        .accessibilityValue(Formats.totalDuration(seconds: stats.seconds))
    }

    private var chip: some View {
        let side = textSize * Self.chipScale
        let shape = RoundedRectangle(cornerRadius: side * Self.chipRounding, style: .continuous)
        let ids: [String?] = stats.albums.isEmpty ? [nil] : stats.albums.map(\.coverArt)
        return ZStack {
            ForEach(Array(ids.enumerated()), id: \.offset) { index, id in
                CoverView(id: id, size: .grid, covers: covers)
                    .clipShape(shape)
                    .overlay { shape.strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline) }
                    .blur(radius: index == shown ? 0 : side * Self.chipBlur)
                    .scaleEffect(index == shown ? 1 : Self.chipShrink)
                    .opacity(index == shown ? 1 : 0)
            }
        }
        .frame(width: side, height: side)
        .elevation(.tile)
        .accessibilityHidden(true)
    }

    private var backdrop: some View {
        ZStack {
            Rectangle().fill(.quinary)
            ForEach(Array(stats.albums.enumerated()), id: \.offset) { index, album in
                if let id = album.coverArt {
                    Color.clear
                        .overlay {
                            CoverView(id: id, size: .grid, covers: covers)
                                .aspectRatio(1, contentMode: .fill)
                                .blur(radius: Self.blur)
                        }
                        .clipped()
                        .opacity(index == shown ? 1 : 0)
                }
            }
            if stats.albums.contains(where: { $0.coverArt != nil }) {
                Rectangle().fill(.thinMaterial)
            }
        }
        .accessibilityHidden(true)
    }

    public static let regularSize: CGFloat = 56
    public static let compactSize: CGFloat = 40
    private static let dwell: Duration = .seconds(2.4)
    private static let wordGap: CGFloat = 0.24
    private static let lineOverlap: CGFloat = 0.1
    private static let tightening: CGFloat = 0.03
    private static let shrink: CGFloat = 0.5
    private static let chipScale: CGFloat = 0.94
    private static let chipRounding: CGFloat = 0.22
    private static let chipBlur: CGFloat = 0.18
    private static let chipShrink: CGFloat = 0.7
    private static let edgeOpacity = 0.14
    private static let blur: CGFloat = 48
}

// MARK: - Figures

public struct ListeningFigures: View {
    let stats: ListeningStats
    let columns: Int

    public init(stats: ListeningStats, columns: Int) {
        self.stats = stats
        self.columns = columns
    }

    private struct Figure: Identifiable {
        let id: Int
        let value: Int
        let label: String
        let detail: String?
    }

    private var figures: [Figure] {
        [
            Figure(
                id: 0, value: stats.plays, label: String(localized: "Plays", bundle: .module),
                detail: ListeningLabels.playsPerDay(stats)
            ),
            Figure(
                id: 1, value: stats.trackCount, label: String(localized: "Songs", bundle: .module),
                detail: stats.tracks.first?.name
            ),
            Figure(
                id: 2, value: stats.artistCount, label: String(localized: "Artists", bundle: .module),
                detail: stats.artists.first?.name
            ),
            Figure(
                id: 3, value: stats.activeDays, label: String(localized: "Days With Music", bundle: .module),
                detail: ListeningLabels.streak(stats)
            ),
        ]
    }

    public var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.m, alignment: .top), count: max(columns, 1)),
            spacing: Spacing.m
        ) {
            ForEach(figures) { figure in
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: figure.value.formatted())
                        .font(.system(size: Self.numberSize, weight: .bold))
                        .tracking(-Self.numberSize * Self.tightening)
                        .contentTransition(.numericText())
                        .minimumScaleFactor(Self.shrink)
                    Text(verbatim: figure.label)
                        .font(.subheadline.weight(.semibold))
                    Text(verbatim: figure.detail ?? " ")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .padding(Spacing.l)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quinary, in: .rect(cornerRadius: Radius.artwork))
                .accessibilityElement(children: .combine)
            }
        }
        .animation(Motion.standard, value: stats.plays)
    }

    private static let numberSize: CGFloat = 34
    private static let tightening: CGFloat = 0.02
    private static let shrink: CGFloat = 0.6
}

// MARK: - Timeline

public struct ListeningTimelineCard: View {
    let stats: ListeningStats

    @State private var selection: Date?

    public init(stats: ListeningStats) {
        self.stats = stats
    }

    private var selected: ListeningStats.Bucket? {
        guard let selection else { return nil }
        return stats.timeline.last { $0.start <= selection }
    }

    private var title: String {
        switch stats.granularity {
        case .day: String(localized: "Day by Day", bundle: .module)
        case .month: String(localized: "Month by Month", bundle: .module)
        }
    }

    public var body: some View {
        let selected = selected
        ListeningCard(
            title: title,
            detail: selected.map { ListeningLabels.caption(for: $0, granularity: stats.granularity) } ?? ListeningLabels.average(stats)
        ) {
            chart(selected: selected)
        }
    }

    private func chart(selected: ListeningStats.Bucket?) -> some View {
        let usesHours = (stats.timeline.map(\.seconds).max() ?? 0) >= Self.hourThreshold
        let divisor = usesHours ? Self.secondsPerHour : Self.secondsPerMinute
        let unit: Calendar.Component = stats.granularity == .day ? .day : .month
        let dates: Date.FormatStyle = stats.granularity == .day ? .dateTime.day().month(.abbreviated) : .dateTime.month(.abbreviated)
        return Chart(stats.timeline) { bucket in
            BarMark(
                x: .value(String(localized: "Date", bundle: .module), bucket.start, unit: unit),
                y: .value(String(localized: "Listening Time", bundle: .module), Double(bucket.seconds) / divisor)
            )
            .foregroundStyle(Palette.accent.gradient)
            .opacity(selected == nil || selected == bucket ? 1 : Self.dimmed)
            .cornerRadius(Self.barRadius)
            .accessibilityValue(Formats.totalDuration(seconds: bucket.seconds))
        }
        .chartXSelection(value: $selection)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: Self.dateLabels)) { _ in
                AxisValueLabel(format: dates, centered: true)
            }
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
    private static let dateLabels = 6
    private static let barRadius: CGFloat = 3
    private static let dimmed = 0.35
    private static let height: CGFloat = 200
}

// MARK: - Artists

public struct ListeningArtists: View {
    let artists: [ListeningStats.Leader]
    let artistCovers: ArtistCovers
    let covers: CoverArtCache
    let side: CGFloat
    let open: (ListeningStats.Leader) -> Void

    public init(
        artists: [ListeningStats.Leader], artistCovers: ArtistCovers, covers: CoverArtCache, side: CGFloat,
        open: @escaping (ListeningStats.Leader) -> Void
    ) {
        self.artists = artists
        self.artistCovers = artistCovers
        self.covers = covers
        self.side = side
        self.open = open
    }

    public var body: some View {
        ListeningCard(title: String(localized: "Top Artists", bundle: .module)) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.l) {
                    ForEach(artists) { artist in
                        Button {
                            open(artist)
                        } label: {
                            ArtistChip(
                                name: artist.name.isEmpty ? String(localized: "Unknown Artist", bundle: .module) : artist.name,
                                detail: Formats.totalDuration(seconds: artist.seconds),
                                coverID: artistCovers.coverArt(artistKey: artist.id),
                                covers: covers,
                                side: side
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, Spacing.xs)
            }
            .scrollIndicators(.hidden)
        }
    }
}

// MARK: - Ranking

public struct ListeningRanking: View {
    let title: String
    let leaders: [ListeningStats.Leader]
    let covers: CoverArtCache
    let clicks: Int
    let open: (Int) -> Void

    public init(
        title: String, leaders: [ListeningStats.Leader], covers: CoverArtCache, clicks: Int = 1,
        open: @escaping (Int) -> Void
    ) {
        self.title = title
        self.leaders = leaders
        self.covers = covers
        self.clicks = clicks
        self.open = open
    }

    public var body: some View {
        ListeningCard(title: title) {
            VStack(spacing: Spacing.xxs) {
                ForEach(leaders.indices, id: \.self) { index in
                    if clicks == 1 {
                        Button {
                            open(index)
                        } label: {
                            ListeningRankRow(rank: index + 1, leader: leaders[index], covers: covers)
                        }
                        .buttonStyle(.plain)
                    } else {
                        ListeningRankRow(rank: index + 1, leader: leaders[index], covers: covers)
                            .onTapGesture(count: clicks) { open(index) }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction { open(index) }
                    }
                }
            }
            .padding(.horizontal, -Spacing.s)
        }
    }
}

struct ListeningRankRow: View {
    let rank: Int
    let leader: ListeningStats.Leader
    let covers: CoverArtCache

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(Self.tint(rank))
                .frame(width: Self.rankWidth)
            CoverView(id: leader.coverArt, size: .thumbnail, covers: covers)
                .frame(width: CoverMetric.row, height: CoverMetric.row)
                .clipShape(.rect(cornerRadius: Radius.thumbnail))
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: leader.name)
                    .font(.body.weight(.medium))
                Text(verbatim: leader.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            Text(verbatim: Formats.playCount(leader.plays))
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
        .accessibilityElement(children: .combine)
    }

    private static func tint(_ rank: Int) -> Color {
        switch rank {
        case 1: Palette.rankGold
        case 2: Palette.rankSilver
        case 3: Palette.rankBronze
        default: .secondary
        }
    }

    private static let rankWidth: CGFloat = 22
}

// MARK: - Genres

public struct ListeningGenres: View {
    let genres: [ListeningStats.Leader]
    let open: (String) -> Void

    public init(genres: [ListeningStats.Leader], open: @escaping (String) -> Void) {
        self.genres = genres
        self.open = open
    }

    public var body: some View {
        let longest = max(genres.map(\.seconds).max() ?? 0, 1)
        ListeningCard(title: String(localized: "Genres", bundle: .module)) {
            VStack(alignment: .leading, spacing: Spacing.m) {
                ForEach(genres) { genre in
                    Button {
                        open(genre.id)
                    } label: {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            HStack(spacing: Spacing.s) {
                                Text(verbatim: genre.name)
                                    .font(.body.weight(.medium))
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
                                    .fill(Palette.accent.gradient)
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
    }

    private static let thickness: CGFloat = 6
}

// MARK: - Clock

public struct ListeningClock: View {
    let stats: ListeningStats

    public init(stats: ListeningStats) {
        self.stats = stats
    }

    public var body: some View {
        let calendar = Calendar.current
        let peak = stats.busiestHour
        ListeningCard(title: String(localized: "When You Listen", bundle: .module)) {
            Grid(horizontalSpacing: Spacing.xxs, verticalSpacing: Spacing.xxs) {
                ForEach(stats.hours.indices, id: \.self) { day in
                    GridRow {
                        Text(verbatim: ListeningLabels.weekday(day, symbols: calendar.shortWeekdaySymbols, calendar: calendar))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .gridColumnAlignment(.leading)
                        ForEach(stats.hours[day].indices, id: \.self) { hour in
                            RoundedRectangle(cornerRadius: Self.cellRadius)
                                .fill(Self.fill(stats.hours[day][hour], peak: peak))
                                .frame(height: Self.cell)
                        }
                    }
                }
                GridRow {
                    Color.clear
                        .gridCellUnsizedAxes([.horizontal, .vertical])
                    ForEach(Self.labelledHours, id: \.self) { hour in
                        Text(verbatim: ListeningLabels.time(hour, calendar: calendar))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .gridCellColumns(Self.labelStep)
                    }
                }
            }
            .accessibilityHidden(true)
            if let busiest = ListeningLabels.busiest(stats, calendar: calendar) {
                Text(verbatim: busiest)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private static func fill(_ plays: Int, peak: Int) -> AnyShapeStyle {
        guard plays > 0, peak > 0 else { return AnyShapeStyle(.quinary) }
        let share = Double(plays) / Double(peak)
        return AnyShapeStyle(Palette.accent.opacity(faintest + (1 - faintest) * share))
    }

    private static let labelStep = 6
    private static let labelledHours = Array(stride(from: 0, to: ListeningStats.hoursPerDay, by: labelStep))
    private static let cell: CGFloat = 14
    private static let cellRadius: CGFloat = 3
    private static let faintest = 0.25
}
