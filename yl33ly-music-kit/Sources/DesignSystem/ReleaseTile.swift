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
        VStack(alignment: .leading, spacing: Spacing.s - Spacing.xxs) {
            CoverView(id: coverID, size: .grid, covers: covers)
                .clipShape(.rect(cornerRadius: Radius.tile))
                .elevation(.tile)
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
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: title)
                    .font(.subheadline.weight(.medium))
                Group {
                    Text(verbatim: artist)
                    Text(verbatim: detail)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .lineLimit(1)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
