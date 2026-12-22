import LibraryStore
import SwiftUI
import Tokens

public enum ReplaySection: CaseIterable, Identifiable, Sendable {
    case songs, albums, artists, genres

    public var id: Self { self }

    var title: String {
        switch self {
        case .songs: String(localized: "Top Songs", bundle: .module)
        case .albums: String(localized: "Top Albums", bundle: .module)
        case .artists: String(localized: "Top Artists", bundle: .module)
        case .genres: String(localized: "Top Genres", bundle: .module)
        }
    }

    func entries(of replay: Replay) -> [Replay.Entry] {
        switch self {
        case .songs: replay.songs
        case .albums: replay.albums
        case .artists: replay.artists
        case .genres: replay.genres
        }
    }
}

public struct ReplayRankings: View {
    let replay: Replay
    let covers: CoverArtCache
    let open: (ReplaySection, Replay.Entry) -> Void

    public init(replay: Replay, covers: CoverArtCache, open: @escaping (ReplaySection, Replay.Entry) -> Void) {
        self.replay = replay
        self.covers = covers
        self.open = open
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            ReplayTotals(replay: replay)
            LazyVGrid(columns: Self.columns, alignment: .leading, spacing: Spacing.xl) {
                ForEach(ReplaySection.allCases) { section in
                    let entries = section.entries(of: replay)
                    if !entries.isEmpty { ranking(section, entries) }
                }
            }
        }
    }

    private func ranking(_ section: ReplaySection, _ entries: [Replay.Entry]) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(verbatim: section.title)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                Button { open(section, entry) } label: {
                    ReplayRow(rank: index + 1, entry: entry, section: section, covers: covers)
                }
                .buttonStyle(.plain)
                #if os(macOS)
                .pointerStyle(.link)
                #endif
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private static let columns = [GridItem(.adaptive(minimum: 300), spacing: Spacing.xl, alignment: .top)]
}

private struct ReplayTotals: View {
    let replay: Replay

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xl) {
            total(replay.plays.formatted(), String(localized: "Plays", bundle: .module))
            total(Formats.totalDuration(seconds: replay.seconds), String(localized: "Listening Time", bundle: .module))
        }
    }

    private func total(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(verbatim: value)
                .font(.title2.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(verbatim: label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct ReplayRow: View {
    let rank: Int
    let entry: Replay.Entry
    let section: ReplaySection
    let covers: CoverArtCache

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: rank.formatted())
                .font(.headline)
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: Self.rankWidth)
            artwork
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: entry.title)
                    .font(.body.weight(.medium))
                if !entry.subtitle.isEmpty {
                    Text(verbatim: entry.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            Spacer(minLength: Spacing.s)
            PlayCountBadge(count: entry.plays)
                .accessibilityLabel(Text(Formats.count(
                    entry.plays, one: String(localized: "play", bundle: .module), many: String(localized: "plays", bundle: .module)
                )))
        }
        .frame(minHeight: CoverMetric.row)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var artwork: some View {
        switch section {
        case .songs, .albums:
            CoverView(id: entry.coverID, size: .thumbnail, covers: covers)
                .frame(width: CoverMetric.row, height: CoverMetric.row)
                .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
        case .artists:
            ArtistImage(id: entry.coverID, size: .thumbnail, covers: covers)
                .frame(width: CoverMetric.row, height: CoverMetric.row)
        case .genres:
            EmptyView()
        }
    }

    private static let rankWidth: CGFloat = 28
}

public struct ReplayShareCard: View {
    let title: String
    let period: String
    let replay: Replay
    let cover: CGImage?

    @MainActor
    public static func image(title: String, period: String, replay: Replay, covers: CoverArtCache) async -> Image? {
        var cover: CGImage?
        if let id = replay.albums.first?.coverID ?? replay.songs.first?.coverID {
            cover = try? await covers.image(id: id, size: .large)
        }
        guard !Task.isCancelled else { return nil }
        let renderer = ImageRenderer(content: ReplayShareCard(title: title, period: period, replay: replay, cover: cover))
        renderer.scale = scale
        renderer.isOpaque = true
        return renderer.cgImage.map { Image(decorative: $0, scale: scale) }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            HStack(alignment: .center, spacing: Spacing.l) {
                if let cover {
                    Image(decorative: cover, scale: 1)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: Self.coverSide, height: Self.coverSide)
                        .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(verbatim: title)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text(verbatim: period)
                        .font(.title.weight(.bold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }
            ReplayTotals(replay: replay)
            HStack(alignment: .top, spacing: Spacing.l) {
                list(.artists)
                list(.songs)
            }
            Spacer(minLength: 0)
            Text(verbatim: "yl33ly Music")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(Spacing.xl)
        .frame(width: Self.width, height: Self.height, alignment: .topLeading)
        .background {
            LinearGradient(colors: [Color(white: 0.2), .black], startPoint: .top, endPoint: .bottom)
        }
        .environment(\.colorScheme, .dark)
    }

    private func list(_ section: ReplaySection) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(verbatim: section.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(Array(section.entries(of: replay).prefix(Self.rows).enumerated()), id: \.element.id) { index, entry in
                Text(verbatim: "\(index + 1)  \(entry.title)")
                    .font(.callout.weight(.medium))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static let scale: CGFloat = 3
    private static let width: CGFloat = 400
    private static let height: CGFloat = 500
    private static let coverSide: CGFloat = 112
    private static let rows = 5
}
