#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TopArtistsShelf: View {
    struct Entry: Identifiable {
        let id: String
        let name: String
        let detail: String
    }

    let entries: [Entry]
    let session: AppModel.Session
    let margin: CGFloat

    @Environment(Navigator.self) private var navigator: Navigator?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Top Artists")
                .font(.title3.weight(.semibold))
                .tracking(-0.3)
                .padding(.horizontal, margin)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.m) {
                    ForEach(entries) { entry in
                        Button {
                            navigator?.show(.artist(key: entry.id, name: entry.name))
                        } label: {
                            ArtistChip(
                                name: entry.name.isEmpty ? String(localized: "Unknown Artist") : entry.name,
                                detail: entry.detail,
                                coverID: session.content.artistCovers.coverArt(artistKey: entry.id),
                                covers: session.covers,
                                side: Self.imageSize
                            )
                        }
                        .buttonStyle(PressStyle())
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .scrollClipDisabled()
        }
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.l)
    }

    static let minimum = 3
    private static let imageSize: CGFloat = 84
}
#endif
