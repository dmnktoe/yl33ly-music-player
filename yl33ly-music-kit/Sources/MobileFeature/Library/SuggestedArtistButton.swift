#if os(iOS)
import DesignSystem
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
        .buttonStyle(PressStyle())
        .sheet(isPresented: $isOpen) {
            SuggestedArtistSheet(artist: artist)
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

private struct SuggestedArtistSheet: View {
    let artist: SuggestedArtist

    @Environment(\.dismiss) private var dismiss
    @State private var links: [ArtistLink] = []

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(links + [artist.link].compactMap(\.self)) { link in
                        Link(destination: link.url) {
                            Label(link.service.title, systemImage: link.service.systemImage)
                        }
                    }
                } header: {
                    if !artist.comment.isEmpty {
                        Text(verbatim: artist.comment)
                            .textCase(nil)
                    }
                } footer: {
                    Text("Not in your library. Based on “\(artist.basedOn)”.")
                }
            }
            .navigationTitle(artist.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .task { links = await MusicBrainz.profile(artistID: artist.id)?.links ?? [] }
    }
}
#endif
