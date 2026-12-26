import SwiftUI
import Tokens

public struct Tile<Cover: View, Caption: View>: View {
    let alignment: HorizontalAlignment
    let showsCaption: Bool
    let cover: Cover
    let caption: Caption

    public init(
        alignment: HorizontalAlignment = .leading, showsCaption: Bool = true,
        @ViewBuilder cover: () -> Cover, @ViewBuilder caption: () -> Caption
    ) {
        self.alignment = alignment
        self.showsCaption = showsCaption
        self.cover = cover()
        self.caption = caption()
    }

    public var body: some View {
        VStack(alignment: alignment, spacing: TileMetric.captionGap) {
            cover
            if showsCaption {
                VStack(alignment: alignment, spacing: TileMetric.lineGap) {
                    caption
                }
                .lineLimit(1)
            }
        }
    }
}

public struct TileCaption: View {
    let title: String
    let detail: String

    public init(title: String, detail: String) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        Text(verbatim: title)
            .font(CardFont.title)
            .foregroundStyle(.primary)
        Text(verbatim: detail)
            .font(CardFont.detail)
            .foregroundStyle(.secondary)
    }
}

public enum TileMetric {
    public static let captionGap = Spacing.s - Spacing.xxs
    public static let lineGap = Spacing.xxs
}

extension View {
    public func tileCover() -> some View {
        clipShape(.rect(cornerRadius: Radius.tile, style: .continuous))
            .elevation(.tile)
    }
}
