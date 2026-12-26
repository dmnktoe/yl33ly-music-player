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
                    .font(CardFont.heading)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.s)
                if let detail {
                    Text(verbatim: detail)
                        .font(CardFont.detail)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            content
        }
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.quinary, in: .rect(cornerRadius: Radius.artwork, style: .continuous))
    }
}

// MARK: - Hero

public struct ListeningHero: View {
    let stats: ListeningStats
    let covers: CoverArtCache
    let textSize: CGFloat
    let openArtist: (ListeningStats.Leader) -> Void
    let playTrack: (ListeningStats.Leader) -> Void

    @State private var turn = 0
    @State private var artistTurn = 0
    @State private var trackTurn = 0
    @State private var stepsLeft = 0
    @State private var hasSpun = false
    @State private var isArtistHovered = false
    @State private var isTrackHovered = false
    @State private var shuffling: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        stats: ListeningStats, covers: CoverArtCache, textSize: CGFloat,
        openArtist: @escaping (ListeningStats.Leader) -> Void, playTrack: @escaping (ListeningStats.Leader) -> Void
    ) {
        self.stats = stats
        self.covers = covers
        self.textSize = textSize
        self.openArtist = openArtist
        self.playTrack = playTrack
    }

    private var shown: Int { stats.albums.indices.contains(turn) ? turn : 0 }

    public var body: some View {
        headline
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: textHeight, alignment: .top)
            .mask { fade.padding(-Spacing.xl) }
            .padding(Spacing.xl)
            .overlay(alignment: .bottomTrailing) {
                if canShuffle {
                    shuffleButton.padding(Spacing.xl)
                }
            }
            .modifier(CoverGlassCard(coverIDs: stats.albums.map(\.coverArt), shown: shown, covers: covers))
            .task(id: reduceMotion ? [] : stats.albums.map(\.id)) {
                shuffling?.cancel()
                turn = 0
                artistTurn = 0
                trackTurn = 0
                stepsLeft = 0
                guard !reduceMotion, !hasSpun, stats.albums.count > 1 else { return }
                let count = stats.albums.count
                await spin(steps: count * max(Self.spinSteps / count, 1), artist: 0, track: 0)
                hasSpun = !Task.isCancelled
            }
    }

    private var isCompact: Bool { textSize < Self.regularSize }

    private var textHeight: CGFloat {
        let scale = isCompact ? Self.compactHeightScale : Self.regularHeightScale
        return textSize * scale - 2 * Spacing.xl
    }

    private var fade: some View {
        LinearGradient(
            stops: [
                .init(color: .black, location: Self.fadeStart),
                .init(color: .clear, location: Self.fadeEnd),
            ],
            startPoint: .top, endPoint: .bottom
        )
    }

    private func spin(steps: Int, artist: Int, track: Int) async {
        let start = shown
        let count = max(stats.albums.count, 1)
        stepsLeft = steps
        for step in 1...steps {
            let progress = Double(step - 1) / Double(max(steps - 1, 1))
            let pause = Self.firstPause * pow(Self.lastPause / Self.firstPause, progress)
            try? await Task.sleep(for: .seconds(pause))
            guard !Task.isCancelled else { return }
            withAnimation(.smooth(duration: pause)) {
                turn = (start + step) % count
                stepsLeft = steps - step
                if step == steps {
                    artistTurn = artist
                    trackTurn = track
                }
            }
        }
    }

    private func shuffle() {
        guard stepsLeft == 0 else { return }
        let count = max(stats.albums.count, 1)
        let album = ListeningLabels.another(than: shown, of: stats.albums.count)
        let artist = ListeningLabels.another(than: artistTurn, of: artists.count)
        let track = ListeningLabels.another(than: trackTurn, of: tracks.count)
        guard !reduceMotion else {
            turn = album
            artistTurn = artist
            trackTurn = track
            return
        }
        let laps = max(Self.shuffleSteps / count, 1)
        let steps = laps * count + (album + count - shown) % count
        shuffling = Task { await spin(steps: steps, artist: artist, track: track) }
    }

    private var canShuffle: Bool {
        [stats.albums.count, artists.count, tracks.count].contains { $0 > 1 }
    }

    private var shuffleButton: some View {
        Button(action: shuffle) {
            Label(String(localized: "Shuffle", bundle: .module), systemImage: "shuffle")
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .frame(width: Self.shuffleSide, height: Self.shuffleSide)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        #if os(macOS)
        .help(Text("Shuffle", bundle: .module))
        #endif
    }

    private var time: [String] {
        ListeningLabels.reel(Formats.durationParts(seconds: stats.seconds, isCompact: isCompact), stepsLeft: stepsLeft)
    }

    private var artist: ListeningStats.Leader? {
        artists.indices.contains(artistTurn) ? artists[artistTurn] : artists.first
    }

    private var track: ListeningStats.Leader? {
        tracks.indices.contains(trackTurn) ? tracks[trackTurn] : tracks.first
    }

    private var artists: [ListeningStats.Leader] { stats.artists.filter { !$0.name.isEmpty } }
    private var tracks: [ListeningStats.Leader] { stats.tracks.filter { !$0.name.isEmpty } }

    private func titleParts(_ title: String) -> [String] {
        let words = title.split(whereSeparator: \.isWhitespace).map(String.init)
        return words.isEmpty ? [title] : words
    }

    private var headline: some View {
        SentenceFlow(spacing: textSize * Self.wordGap, linePitch: textSize * Self.linePitch) {
            ForEach(Array(ListeningLabels.headline(namesLeaders: artist != nil && track != nil).enumerated()), id: \.offset) { _, piece in
                switch piece.content {
                case .word(let word):
                    Text(verbatim: word)
                        .foregroundStyle(.secondary)
                        .sentenceAttached(piece.isAttached)
                case .time:
                    ForEach(Array(time.enumerated()), id: \.offset) { index, part in
                        (stepsLeft > 0 ? Text(verbatim: part).monospacedDigit() : Text(verbatim: part))
                            .contentTransition(.numericText())
                            .sentenceAttached(index == 0 && piece.isAttached)
                    }
                case .cover:
                    chip
                        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + textSize * Self.capMiddle }
                        .sentenceAttached(piece.isAttached)
                case .artist:
                    if let artist {
                        HeadlineLink(title: artist.name, isHovered: $isArtistHovered) { openArtist(artist) }
                            .sentenceAttached(piece.isAttached)
                    }
                case .track:
                    if let track {
                        let parts = titleParts(track.name)
                        ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                            HeadlineLink(
                                title: part, playSize: index == parts.count - 1 ? textSize * Self.playScale : nil,
                                isHovered: $isTrackHovered
                            ) { playTrack(track) }
                            .font(EditorialFont.italic(size: textSize))
                            .sentenceAttached(index == 0 && piece.isAttached)
                        }
                    }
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
        .accessibilityActions {
            if let artist {
                Button {
                    openArtist(artist)
                } label: {
                    Text("Go to Artist", bundle: .module)
                }
            }
            if let track {
                Button {
                    playTrack(track)
                } label: {
                    Text("Play", bundle: .module)
                }
            }
        }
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
                    .zIndex(index == shown ? 1 : 0)
            }
        }
        .frame(width: side, height: side)
        .elevation(.tile)
        .accessibilityHidden(true)
    }

    public static let regularSize: CGFloat = 68
    public static let compactSize: CGFloat = 44
    private static let regularHeightScale: CGFloat = 5.2
    private static let compactHeightScale: CGFloat = 7.6
    private static let fadeStart: CGFloat = 0.78
    private static let fadeEnd: CGFloat = 0.94
    private static let spinSteps = 15
    private static let playScale: CGFloat = 0.6
    private static let shuffleSteps = 8
    private static let shuffleSide: CGFloat = 44
    private static let firstPause = 0.07
    private static let lastPause = 0.55
    private static let wordGap: CGFloat = 0.24
    private static let linePitch: CGFloat = 1.16
    private static let capMiddle: CGFloat = 0.36
    private static let tightening: CGFloat = 0.03
    private static let shrink: CGFloat = 0.5
    private static let chipScale: CGFloat = 0.94
    private static let chipRounding: CGFloat = 0.22
    private static let chipBlur: CGFloat = 0.18
    private static let chipShrink: CGFloat = 0.7
    private static let edgeOpacity = 0.14
}

private struct HeadlineLink: View {
    let title: String
    var playSize: CGFloat?
    @Binding var isHovered: Bool
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(alignment: .firstTextBaseline, spacing: (playSize ?? 0) * Self.playGap) {
                Text(verbatim: title)
                    .underline(isHovered)
                    .contentTransition(.opacity)
                if let playSize {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: playSize))
                        .symbolRenderingMode(.hierarchical)
                        .alignmentGuide(.firstTextBaseline) { $0[.firstTextBaseline] + playSize * Self.playLift }
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        #if os(macOS)
        .pointerStyle(.link)
        #endif
    }

    private static let playGap: CGFloat = 0.3
    private static let playLift: CGFloat = 0.12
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
            columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.l, alignment: .top), count: max(columns, 1)),
            spacing: Spacing.l
        ) {
            ForEach(figures) { figure in
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: figure.value.formatted())
                        .font(.system(size: Self.numberSize, weight: .bold))
                        .tracking(-Self.numberSize * Self.tightening)
                        .contentTransition(.numericText())
                        .minimumScaleFactor(Self.shrink)
                    Text(verbatim: figure.label)
                        .font(CardFont.title)
                    Text(verbatim: figure.detail ?? " ")
                        .font(CardFont.detail)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .padding(Spacing.l)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quinary, in: .rect(cornerRadius: Radius.artwork, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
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
            detail: selected.map { ListeningLabels.caption(for: $0, granularity: stats.granularity) } ?? ListeningLabels.summary(stats)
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
                    .font(CardFont.detail)
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: Self.gridLines)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(verbatim: Self.label(seconds: amount * divisor))
                            .font(CardFont.detail)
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
                                detail: Formats.shortDuration(seconds: artist.seconds),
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
            .contentMargins(.horizontal, Spacing.l, for: .scrollContent)
            .padding(.horizontal, -Spacing.l)
        }
    }
}

// MARK: - Ranking

public struct ListeningRanking: View {
    let title: String
    let leaders: [ListeningStats.Leader]
    let covers: CoverArtCache
    let clicks: Int
    let openArtist: ((ArtistCredit) -> Void)?
    let open: (Int) -> Void

    public init(
        title: String, leaders: [ListeningStats.Leader], covers: CoverArtCache, clicks: Int = 1,
        openArtist: ((ArtistCredit) -> Void)? = nil, open: @escaping (Int) -> Void
    ) {
        self.title = title
        self.leaders = leaders
        self.covers = covers
        self.clicks = clicks
        self.openArtist = openArtist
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
                            ListeningRankRow(
                                rank: index + 1, leader: leaders[index], covers: covers, isLink: true, openArtist: openArtist
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        ListeningRankRow(
                            rank: index + 1, leader: leaders[index], covers: covers, isLink: false, openArtist: openArtist
                        )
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
    let isLink: Bool
    let openArtist: ((ArtistCredit) -> Void)?

    @State private var isHovered = false
    @State private var isNameHovered = false

    private var linkedArtists: [ArtistCredit] {
        leader.artists.allSatisfy { !$0.name.isEmpty } ? leader.artists : []
    }

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(CardFont.title)
                .monospacedDigit()
                .foregroundStyle(Self.tint(rank))
                .frame(width: Self.rankWidth)
            CoverView(id: leader.coverArt, size: .thumbnail, covers: covers)
                .frame(width: CoverMetric.row, height: CoverMetric.row)
                .clipShape(.rect(cornerRadius: Radius.thumbnail))
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: leader.name)
                    .underline(isLink && isNameHovered)
                    .font(CardFont.title)
                    .onHover { isNameHovered = $0 }
                    #if os(macOS)
                    .pointerStyle(isLink ? .link : nil)
                    #endif
                Group {
                    if let openArtist, !linkedArtists.isEmpty {
                        ArtistLinks(linkedArtists, open: openArtist)
                    } else {
                        Text(verbatim: leader.detail)
                    }
                }
                .font(CardFont.detail)
                .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            Text(verbatim: Formats.playCount(leader.plays))
                .font(CardFont.detail)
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

    @State private var hovered: String?

    public init(genres: [ListeningStats.Leader], open: @escaping (String) -> Void) {
        self.genres = genres
        self.open = open
    }

    public var body: some View {
        let longest = max(genres.map(\.seconds).max() ?? 0, 1)
        ListeningCard(title: String(localized: "Genres", bundle: .module)) {
            VStack(alignment: .leading, spacing: Spacing.l) {
                ForEach(genres) { genre in
                    Button {
                        open(genre.id)
                    } label: {
                        VStack(alignment: .leading, spacing: Spacing.s) {
                            HStack(spacing: Spacing.s) {
                                Text(verbatim: genre.name)
                                    .underline(hovered == genre.id)
                                    .font(CardFont.title)
                                Spacer(minLength: Spacing.s)
                                Text(verbatim: Formats.shortDuration(seconds: genre.seconds))
                                    .font(CardFont.detail)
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
                    .onHover { isInside in
                        if isInside {
                            hovered = genre.id
                        } else if hovered == genre.id {
                            hovered = nil
                        }
                    }
                    #if os(macOS)
                    .pointerStyle(.link)
                    #endif
                }
            }
        }
    }

    private static let thickness: CGFloat = 4
}

// MARK: - Clock

public struct ListeningClock: View {
    let stats: ListeningStats
    let hoursPerCell: Int

    public init(stats: ListeningStats, hoursPerCell: Int = 1) {
        self.stats = stats
        self.hoursPerCell = hoursPerCell
    }

    public var body: some View {
        let calendar = Calendar.current
        let days = stats.hours(per: hoursPerCell)
        let peak = days.reduce(0) { max($0, $1.max() ?? 0) }
        ListeningCard(title: String(localized: "When You Listen", bundle: .module)) {
            VStack(spacing: gap) {
                ForEach(days.indices, id: \.self) { day in
                    row {
                        weekday(day, calendar: calendar)
                    } cells: {
                        ForEach(days[day].indices, id: \.self) { cell in
                            RoundedRectangle(cornerRadius: Self.cellRadius)
                                .fill(Self.fill(days[day][cell], peak: peak))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(minHeight: Self.cell, idealHeight: Self.cell, maxHeight: .infinity)
                }
                row {
                    Color.clear.frame(height: 0)
                } cells: {
                    ForEach(Self.labelledHours, id: \.self) { hour in
                        Text(verbatim: ListeningLabels.time(hour, calendar: calendar))
                            .font(CardFont.detail)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.top, Spacing.xxs)
            }
            .accessibilityHidden(true)
            if let busiest = ListeningLabels.busiest(stats, calendar: calendar) {
                Text(verbatim: busiest)
                    .font(CardFont.detail)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var gap: CGFloat { hoursPerCell > 1 ? Spacing.xs : Spacing.xxs }

    private func row(@ViewBuilder label: () -> some View, @ViewBuilder cells: () -> some View) -> some View {
        HStack(spacing: Spacing.s) {
            ZStack(alignment: .leading) {
                ForEach(stats.hours.indices, id: \.self) { day in
                    weekday(day, calendar: .current)
                        .frame(height: 0)
                        .hidden()
                }
                label()
            }
            .fixedSize(horizontal: true, vertical: false)
            HStack(spacing: gap) {
                cells()
            }
        }
    }

    private func weekday(_ day: Int, calendar: Calendar) -> some View {
        Text(verbatim: ListeningLabels.weekday(day, symbols: calendar.shortStandaloneWeekdaySymbols, calendar: calendar))
            .font(CardFont.detail)
            .foregroundStyle(.secondary)
            .fixedSize()
    }

    private static func fill(_ plays: Int, peak: Int) -> AnyShapeStyle {
        guard plays > 0, peak > 0 else { return AnyShapeStyle(.quinary) }
        let share = Double(plays) / Double(peak)
        return AnyShapeStyle(Palette.accent.opacity(faintest + (1 - faintest) * share))
    }

    private static let labelledHours = Array(stride(from: 0, to: ListeningStats.hoursPerDay, by: 6))
    #if os(macOS)
    private static let cell: CGFloat = 14
    #else
    private static let cell: CGFloat = 20
    #endif
    private static let cellRadius: CGFloat = 3
    private static let faintest = 0.25
}
