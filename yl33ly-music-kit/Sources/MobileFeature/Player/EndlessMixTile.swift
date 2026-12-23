#if os(iOS)
import LibraryStore
import SwiftUI
import Tokens

struct EndlessMixTile: View {
    let coverID: String?
    let covers: CoverArtCache

    @State private var image: CGImage?

    var body: some View {
        Image(systemName: "infinity")
            .fontWeight(.semibold)
            .foregroundStyle(image == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
            .frame(width: CoverMetric.row, height: CoverMetric.row)
            .background {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                        .overlay(.black.opacity(Self.shade))
                } else {
                    Rectangle().fill(.fill.tertiary)
                }
            }
            .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
            .accessibilityHidden(true)
            .task(id: coverID) {
                image = coverID.flatMap { covers.cachedImage(id: $0, size: .grid) }
                guard let coverID, image == nil else { return }
                let loaded = try? await covers.image(id: coverID, size: .grid)
                guard !Task.isCancelled else { return }
                withAnimation(Motion.standard) { image = loaded }
            }
    }

    private static let shade = 0.5
}
#endif
