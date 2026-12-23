import LibraryStore
import SwiftUI
import Tokens

public struct MixTile: View {
    public enum Look {
        case symbol(String, tint: Color)
        case artwork([String])
    }

    let title: String
    let detail: String
    let look: Look
    let covers: CoverArtCache

    @Environment(\.redactionReasons) private var redactionReasons

    public init(title: String, detail: String, look: Look, covers: CoverArtCache) {
        self.title = title
        self.detail = detail
        self.look = look
        self.covers = covers
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            icon
                .frame(height: Self.iconSide)
                .accessibilityHidden(true)
            Spacer(minLength: Spacing.m)
            Text(verbatim: title)
                .font(.headline)
                .minimumScaleFactor(Self.titleMinimumScale)
            Text(verbatim: detail)
                .font(.footnote.weight(.medium))
                .foregroundStyle(isTinted ? AnyShapeStyle(.white.opacity(Emphasis.secondaryOnArtwork)) : AnyShapeStyle(.secondary))
                .monospacedDigit()
        }
        .lineLimit(1)
        .foregroundStyle(isTinted ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .padding(Spacing.l)
        .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, alignment: .leading)
        .background { background }
        .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
        .contentShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var isTinted: Bool {
        guard case .symbol = look else { return false }
        return redactionReasons.isEmpty
    }

    @ViewBuilder
    private var icon: some View {
        switch look {
        case .symbol(let name, _):
            Image(systemName: name)
                .font(.title2.weight(.semibold))
        case .artwork(let coverIDs):
            PlaylistArtwork(coverIDs: coverIDs, covers: covers, isThumbnail: true)
                .clipShape(.rect(cornerRadius: Radius.thumbnail, style: .continuous))
        }
    }

    @ViewBuilder
    private var background: some View {
        if case .symbol(_, let tint) = look, redactionReasons.isEmpty {
            LinearGradient(
                colors: [tint, tint.mix(with: .black, by: Self.depth)], startPoint: .topLeading, endPoint: .bottomTrailing
            )
        } else {
            Rectangle().fill(.quaternary)
        }
    }

    private static let iconSide: CGFloat = 36
    private static let minimumHeight: CGFloat = 116
    private static let titleMinimumScale: CGFloat = 0.8
    private static let depth = 0.3
}
