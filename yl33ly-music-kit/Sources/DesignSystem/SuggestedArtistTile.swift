import LibraryStore
import SwiftUI
import Tokens

public struct SuggestedArtistTile: View {
    let name: String
    let basis: String
    let covers: CoverArtCache

    public init(name: String, basis: String, covers: CoverArtCache) {
        self.name = name
        self.basis = basis
        self.covers = covers
    }

    public var body: some View {
        VStack(spacing: Spacing.s) {
            ArtistImage(id: nil, size: .grid, covers: covers)
                .overlay {
                    Circle().strokeBorder(.tertiary, style: StrokeStyle(lineWidth: Stroke.hairline * 2, dash: [Spacing.xs]))
                }
            VStack(spacing: 1) {
                Text(verbatim: name)
                    .font(.callout.weight(.medium))
                Group {
                    Text("Not in Library", bundle: .module)
                    Text(verbatim: basis)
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
