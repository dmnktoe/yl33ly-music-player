#if os(macOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

struct SuggestedArtistButton: View {
    let artist: SuggestedArtist
    let session: AppModel.Session

    @State private var isOpen = false
    @State private var portrait: CGImage?

    var body: some View {
        Button { isOpen = true } label: {
            SuggestedArtistTile(
                name: artist.name, basis: String(localized: "Based on “\(artist.basedOn)”"), portrait: portrait,
                covers: session.covers
            )
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .popover(isPresented: $isOpen, arrowEdge: .top) {
            SuggestedArtistCard(artist: artist, portrait: portrait, covers: session.covers)
        }
        .task(id: artist.id) {
            portrait = MusicBrainz.cachedPortrait(artistID: artist.id)
            guard portrait == nil else { return }
            let loaded = await MusicBrainz.portrait(artistID: artist.id)
            guard !Task.isCancelled else { return }
            portrait = loaded
        }
    }
}

private struct SuggestedArtistCard: View {
    let artist: SuggestedArtist
    let portrait: CGImage?
    let covers: CoverArtCache

    @Environment(\.openURL) private var openURL
    @State private var links: [ArtistLink]?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(spacing: Spacing.m) {
                ArtistPortrait(image: portrait, covers: covers)
                    .frame(width: Self.portraitSide, height: Self.portraitSide)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: artist.name)
                        .font(.headline)
                        .lineLimit(2)
                    Group {
                        if !artist.comment.isEmpty {
                            Text(verbatim: artist.comment)
                        }
                        Text("Based on “\(artist.basedOn)”")
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
            }
            Divider()
            linkArea
                .frame(maxWidth: .infinity)
                .frame(height: Self.linksHeight, alignment: .top)
        }
        .padding(Spacing.l)
        .frame(width: Self.width, alignment: .leading)
        .task {
            let profile = await MusicBrainz.profile(artistID: artist.id)
            guard !Task.isCancelled else { return }
            links = (profile?.links ?? []) + [artist.link].compactMap(\.self)
        }
    }

    @ViewBuilder
    private var linkArea: some View {
        if let links {
            let featured = Self.featured(links)
            let rest = links.filter { !featured.contains($0) }
            VStack(alignment: .leading, spacing: Spacing.m) {
                LazyVGrid(columns: Self.columns, alignment: .leading, spacing: Spacing.s) {
                    ForEach(featured) { link in
                        Link(destination: link.url) {
                            Label(link.service.title, systemImage: link.service.systemImage)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                if !rest.isEmpty {
                    Menu("More Links") {
                        ForEach(rest) { link in
                            Button(link.service.title, systemImage: link.service.systemImage) { openURL(link.url) }
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }
            }
        } else {
            ProgressView()
                .controlSize(.small)
                .frame(maxHeight: .infinity)
        }
    }

    private static func featured(_ links: [ArtistLink]) -> [ArtistLink] {
        let playing = links.filter(\.service.playsMusic)
        return Array((playing.isEmpty ? links : playing).prefix(featuredLimit))
    }

    private static let width: CGFloat = 300
    private static let portraitSide: CGFloat = 56
    private static let linksHeight: CGFloat = 96
    private static let featuredLimit = 4
    private static let columns = [
        GridItem(.flexible(), spacing: Spacing.s), GridItem(.flexible(), spacing: Spacing.s),
    ]
}
#endif
