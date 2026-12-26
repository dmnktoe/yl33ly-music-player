#if os(macOS)
import SwiftUI
import Tokens

enum CoverGrid {
    static let spacing = Spacing.xl

    static func columns(width: CGFloat, coverSize: Double) -> [GridItem] {
        let count = max(1, Int((width - PageHeadline.pageInset * 2 + spacing) / (coverSize + spacing)))
        return Array(repeating: GridItem(.flexible(minimum: minimumWidth), spacing: spacing, alignment: .top), count: count)
    }

    private static let minimumWidth: CGFloat = 40
}
#endif
