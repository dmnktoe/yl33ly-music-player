#if os(macOS)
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
    let open: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Top Artists")
                .font(.title3.weight(.semibold))
                .padding(.horizontal, Self.margin)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Spacing.l) {
                    ForEach(entries) { entry in
                        Button {
                            open(entry.id)
                        } label: {
                            ArtistChip(
                                name: entry.name.isEmpty ? String(localized: "Unknown Artist") : entry.name,
                                detail: entry.detail,
                                coverID: session.content.artistCovers.coverArt(artistKey: entry.id),
                                covers: session.covers,
                                side: Self.side
                            )
                        }
                        .buttonStyle(.plain)
                        .pointerStyle(.link)
                        .help("Show Artist")
                    }
                }
            }
            .scrollIndicators(.never)
            .scrollClipDisabled()
            .contentMargins(.horizontal, Self.margin, for: .scrollContent)
        }
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.m)
    }

    static let minimum = 3
    private static let side: CGFloat = 88
    private static let margin = Spacing.xl
}
#endif
