import LibraryStore
import SwiftUI
import Tokens

public struct CoverCascade: View {
    let coverIDs: [String?]
    let covers: CoverArtCache
    let side: CGFloat
    let step: CGFloat
    let isSpread: Bool
    let fadesBack: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        coverIDs: [String?], covers: CoverArtCache, side: CGFloat, step: CGFloat = 0.22,
        isSpread: Bool = false, fadesBack: Bool = false
    ) {
        self.coverIDs = coverIDs
        self.covers = covers
        self.side = side
        self.step = step
        self.isSpread = isSpread
        self.fadesBack = fadesBack
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            ForEach(Array(coverIDs.enumerated()).reversed(), id: \.offset) { index, coverID in
                cover(coverID, at: index)
            }
        }
        .frame(width: edge(of: coverIDs.count - 1, step: step), height: side, alignment: .leading)
        .contentShape(.rect)
        .animation(reduceMotion ? nil : Motion.notice, value: isSpread)
        .accessibilityHidden(true)
    }

    private func cover(_ coverID: String?, at index: Int) -> some View {
        let length = side * scale(of: index)
        let shape = RoundedRectangle(cornerRadius: length * Self.rounding, style: .continuous)
        let currentStep = isSpread ? step * Self.spread : step
        let depth = Double(index)
        return CoverView(id: coverID, size: index == 0 ? .large : .grid, covers: covers)
            .frame(width: length, height: length)
            .blur(radius: depth * (fadesBack ? Self.softBlur : Self.blur))
            .overlay { Color.black.opacity(fadesBack ? 0 : depth * Self.shade) }
            .clipShape(shape)
            .overlay { shape.strokeBorder(.white.opacity(Self.edgeOpacity), lineWidth: Stroke.hairline) }
            .elevation(index == 0 ? .artwork : .tile)
            .opacity(fadesBack ? 1 - depth * Self.fade : 1)
            .offset(x: edge(of: index, step: currentStep) - length)
    }

    private func scale(of index: Int) -> CGFloat { pow(Self.falloff, CGFloat(index)) }

    private func edge(of index: Int, step: CGFloat) -> CGFloat {
        (0..<max(index, 0)).reduce(side) { $0 + side * step * scale(of: $1) }
    }

    private static let falloff: CGFloat = 0.86
    private static let rounding: CGFloat = 0.055
    private static let blur: CGFloat = 0.5
    private static let softBlur: CGFloat = 3
    private static let shade = 0.08
    private static let fade = 0.3
    private static let spread: CGFloat = 1.12
    private static let edgeOpacity = 0.18
}
