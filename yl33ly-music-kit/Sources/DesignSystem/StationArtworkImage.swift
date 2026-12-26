import CoreGraphics
import SwiftUI

public struct StationArtworkImage: View {
    let name: String?
    let image: CGImage?

    public init(name: String?, image: CGImage?) {
        self.name = name
        self.image = image
    }

    public var body: some View {
        ZStack {
            if let image {
                Rectangle().fill(.white)
                    .padding(Self.backingInset)
                Image(decorative: image, scale: 1)
                    .resizable()
                    .aspectRatio(1, contentMode: .fill)
            } else {
                monogram
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var monogram: some View {
        Rectangle().fill(.quaternary)
            .overlay {
                LinearGradient(colors: [.white.opacity(Self.sheen), .clear], startPoint: .top, endPoint: .bottom)
                    .blendMode(.plusLighter)
            }
            .overlay {
                GeometryReader { proxy in
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: proxy.size.width * Self.symbolScale, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .accessibilityHidden(true)
    }

    private static let backingInset: CGFloat = 1
    private static let symbolScale: CGFloat = 0.34
    private static let sheen = 0.12
}
