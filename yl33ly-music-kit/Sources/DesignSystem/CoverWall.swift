import LibraryStore
import SwiftUI
import Tokens

public struct CoverWall: View {
    let coverIDs: [String]
    let covers: CoverArtCache
    let tint: Color
    let columns: CGFloat

    public init(coverIDs: [String], covers: CoverArtCache, tint: Color, columns: CGFloat = 4.5) {
        self.coverIDs = coverIDs
        self.covers = covers
        self.tint = tint
        self.columns = columns
    }

    public var body: some View {
        GeometryReader { proxy in
            let side = max(proxy.size.width, proxy.size.height) / columns
            VStack(spacing: Self.gap) {
                ForEach(0..<Self.rows, id: \.self) { row in
                    HStack(spacing: Self.gap) {
                        ForEach(0..<Int(columns) + 2, id: \.self) { column in
                            CoverView(id: coverID(row: row, column: column), size: .grid, covers: covers)
                                .frame(width: side, height: side)
                                .clipShape(.rect(cornerRadius: Radius.tile, style: .continuous))
                        }
                    }
                    .offset(x: row.isMultiple(of: 2) ? 0 : -side / 2)
                }
            }
            .rotationEffect(Self.angle)
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .grayscale(1)
        .contrast(Self.contrast)
        .colorMultiply(tint)
        .accessibilityHidden(true)
    }

    private func coverID(row: Int, column: Int) -> String? {
        guard !coverIDs.isEmpty else { return nil }
        return coverIDs[(row * Self.stride + column) % coverIDs.count]
    }

    private static let rows = 6
    private static let stride = 5
    private static let gap = Spacing.s
    private static let angle = Angle.degrees(-14)
    private static let contrast = 0.85
}

public struct FadedCoverWall: View {
    let coverIDs: [String]
    let covers: CoverArtCache
    let tint: Color
    let columns: CGFloat
    let start: UnitPoint
    let end: UnitPoint

    public init(
        coverIDs: [String], covers: CoverArtCache, tint: Color, columns: CGFloat, from start: UnitPoint, to end: UnitPoint
    ) {
        self.coverIDs = coverIDs
        self.covers = covers
        self.tint = tint
        self.columns = columns
        self.start = start
        self.end = end
    }

    public var body: some View {
        CoverWall(coverIDs: coverIDs, covers: covers, tint: tint, columns: columns)
            .opacity(Self.opacity)
            .mask {
                LinearGradient(
                    stops: [.init(color: .clear, location: Self.fadeStart), .init(color: .black, location: 1)],
                    startPoint: start, endPoint: end
                )
            }
    }

    private static let opacity = 0.55
    private static let fadeStart = 0.3
}
