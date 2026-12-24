import LibraryStore
import SwiftUI
import Tokens

public struct SuggestedArtistTile: View {
    let name: String
    let basis: String
    let portrait: CGImage?
    let covers: CoverArtCache

    public init(name: String, basis: String, portrait: CGImage? = nil, covers: CoverArtCache) {
        self.name = name
        self.basis = basis
        self.portrait = portrait
        self.covers = covers
    }

    public var body: some View {
        VStack(spacing: Spacing.s) {
            ArtistPortrait(image: portrait, covers: covers)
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

public struct ArtistPortrait: View {
    let image: CGImage?
    let covers: CoverArtCache

    public init(image: CGImage?, covers: CoverArtCache) {
        self.image = image
        self.covers = covers
    }

    public var body: some View {
        ArtistImage(id: nil, size: .grid, covers: covers)
            .overlay {
                if let image {
                    Color.clear
                        .overlay(alignment: .top) {
                            Image(decorative: image, scale: 1)
                                .resizable()
                                .scaledToFill()
                        }
                        .clipShape(.circle)
                        .transition(.opacity)
                } else {
                    Circle().strokeBorder(.tertiary, style: StrokeStyle(lineWidth: Stroke.hairline * 2, dash: [Spacing.xs]))
                }
            }
            .animation(Motion.standard, value: image == nil)
            .accessibilityHidden(true)
    }
}
