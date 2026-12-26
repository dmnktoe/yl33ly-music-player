import LibraryStore
import SwiftUI
import Tokens

public struct ReleaseTile: View {
    let title: String
    let artist: String
    let detail: String
    let badge: String?
    let coverID: String?
    let covers: CoverArtCache

    public init(title: String, artist: String, detail: String, badge: String?, coverID: String?, covers: CoverArtCache) {
        self.title = title
        self.artist = artist
        self.detail = detail
        self.badge = badge
        self.coverID = coverID
        self.covers = covers
    }

    public var body: some View {
        Tile {
            CoverView(id: coverID, size: .grid, covers: covers)
                .tileCover()
                .overlay(alignment: .topLeading) {
                    if let badge {
                        Text(verbatim: badge)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, Spacing.s)
                            .padding(.vertical, Spacing.xs)
                            .background(.regularMaterial, in: .capsule)
                            .padding(Spacing.s)
                    }
                }
        } caption: {
            TileCaption(title: title, detail: artist)
            Text(verbatim: detail)
                .font(CardFont.detail)
                .foregroundStyle(.secondary)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
