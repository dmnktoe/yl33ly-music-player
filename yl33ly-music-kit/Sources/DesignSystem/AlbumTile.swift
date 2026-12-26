import LibraryStore
import SwiftUI

public struct AlbumTile: View {
    let album: AlbumRow
    let covers: CoverArtCache

    @Environment(\.showsTileTitles) private var showsTitles

    public init(album: AlbumRow, covers: CoverArtCache) {
        self.album = album
        self.covers = covers
    }

    public var body: some View {
        Tile(showsCaption: showsTitles) {
            CoverView(id: album.coverArt, size: .grid, covers: covers)
                .tileCover()
        } caption: {
            TileCaption(title: name, detail: album.artist)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(name), \(album.artist)"), isEnabled: !showsTitles)
        .accessibilityAddTraits(.isButton)
    }

    private var name: String {
        album.name.isEmpty ? String(localized: "Unknown Album", bundle: .module) : album.name
    }
}
