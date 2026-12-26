import LibraryStore
import SwiftUI
import Tokens

public struct GenreTile: Sendable, Identifiable, Equatable {
    public let name: String

    public var id: String { name }

    public init(name: String) {
        self.name = name
    }

    @concurrent
    public static func tiles(genres: [String], albums: [AlbumRow]) async -> [GenreTile] {
        var songs: [String: Int] = [:]
        for album in albums {
            for genre in album.genres {
                songs[genre, default: 0] += album.songCount
            }
        }
        return genres
            .sorted { (songs[$0] ?? 0, $1) > (songs[$1] ?? 0, $0) }
            .map { GenreTile(name: $0) }
    }
}

public struct GenreArtworkView: View {
    let genre: String

    public init(genre: String) {
        self.genre = genre
    }

    public static let aspect: CGFloat = 1.3

    public var body: some View {
        GenreArtwork(style: GenreStyle(genre: genre))
            .aspectRatio(Self.aspect, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

public struct GenreTileView: View {
    let genre: GenreTile

    public init(genre: GenreTile) {
        self.genre = genre
    }

    private static let shape = RoundedRectangle(cornerRadius: Radius.artwork, style: .continuous)
    private static let titleMinimumScale: CGFloat = 0.8
    private static let titleShade = 0.45
    private static let titleShadeRadius: CGFloat = 8
    #if os(macOS)
    private static let titleFont = Font.title2.weight(.semibold)
    #else
    private static let titleFont = Font.title3.weight(.semibold)
    #endif

    public var body: some View {
        GenreArtworkView(genre: genre.name)
            .overlay(alignment: .bottomLeading) { title }
            .clipShape(Self.shape)
            .contentShape(Self.shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(genre.name))
            .accessibilityAddTraits(.isButton)
    }

    private var title: some View {
        Text(genre.name)
            .font(Self.titleFont)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(Self.titleShade), radius: Self.titleShadeRadius)
            .lineLimit(2)
            .minimumScaleFactor(Self.titleMinimumScale)
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.m)
    }
}
