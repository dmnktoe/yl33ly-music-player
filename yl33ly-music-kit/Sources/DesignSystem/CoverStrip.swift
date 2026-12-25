import LibraryStore
import SwiftUI
import Tokens

public struct CoverStrip: View {
    let coverIDs: [String?]
    let covers: CoverArtCache
    let side: CGFloat

    public init(coverIDs: [String?], covers: CoverArtCache, side: CGFloat) {
        self.coverIDs = coverIDs
        self.covers = covers
        self.side = side
    }

    public var body: some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: side)
            .overlay(alignment: .leading) {
                HStack(spacing: Spacing.m) {
                    ForEach(Array(coverIDs.enumerated()), id: \.offset) { _, coverID in
                        CoverView(id: coverID, size: .grid, covers: covers)
                            .frame(width: side, height: side)
                            .clipShape(.rect(cornerRadius: Radius.tile, style: .continuous))
                    }
                }
                .fixedSize()
            }
            .clipped()
            .accessibilityHidden(true)
    }
}
