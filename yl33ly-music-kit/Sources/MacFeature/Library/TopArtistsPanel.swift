#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TopArtistsPanel: View {
    struct Entry: Identifiable {
        let id: String
        let name: String
        let detail: String
    }

    let entries: [Entry]
    let session: AppModel.Session
    let open: (String) -> Void

    var body: some View {
        if entries.count >= Self.minimum {
            ViewThatFits(in: .horizontal) {
                ForEach([Self.limit, 4, 3], id: \.self) { limit in
                    panel(limit: limit)
                }
                Color.clear.frame(width: 0, height: 0)
            }
        }
    }

    private func panel(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Top Artists")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: Spacing.m) {
                ForEach(entries.prefix(limit)) { entry in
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
                    .help("Show Artist")
                }
            }
        }
        .fixedSize()
    }

    static let minimum = 3
    private static let limit = 5
    private static let side: CGFloat = 72
}
#endif
