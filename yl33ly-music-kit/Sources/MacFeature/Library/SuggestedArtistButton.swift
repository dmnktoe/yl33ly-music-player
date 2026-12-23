#if os(macOS)
import DesignSystem
import SwiftUI
import Tokens
import yl33lyMusicCore

struct SuggestedArtistButton: View {
    let artist: SuggestedArtist
    let session: AppModel.Session

    @State private var isOpen = false

    var body: some View {
        Button { isOpen = true } label: {
            SuggestedArtistTile(
                name: artist.name, basis: String(localized: "Based on “\(artist.basedOn)”"), covers: session.covers
            )
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            SuggestedArtistCard(artist: artist)
        }
    }
}

private struct SuggestedArtistCard: View {
    let artist: SuggestedArtist

    @State private var links: [ArtistLink] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: artist.name)
                    .font(.headline)
                if !artist.comment.isEmpty {
                    Text(verbatim: artist.comment)
                        .foregroundStyle(.secondary)
                }
                Text("Not in your library. Based on “\(artist.basedOn)”.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Divider()
            ForEach(links + [artist.link].compactMap(\.self)) { link in
                Link(destination: link.url) {
                    Label(link.service.title, systemImage: link.service.systemImage)
                }
                .buttonStyle(.accentLink)
            }
        }
        .padding(Spacing.l)
        .frame(width: Self.width, alignment: .leading)
        .task { links = await MusicBrainz.profile(artistID: artist.id)?.links ?? [] }
    }

    private static let width: CGFloat = 280
}
#endif
