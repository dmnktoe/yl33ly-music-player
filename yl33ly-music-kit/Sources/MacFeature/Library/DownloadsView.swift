#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct DownloadsView: View {
    let session: AppModel.Session

    @State private var trackIDs: [String] = []
    @State private var sort: TrackSort?
    @AppStorage(SettingsKey.showPlaylistHeader, store: AppProfile.defaults) private var showsHeader = true

    private struct Inputs: Equatable {
        var revision: Int
        var downloaded: Set<String>
    }

    private var downloaded: Set<String> { session.downloads.downloadedIDs }

    var body: some View {
        VStack(spacing: 0) {
            if !trackIDs.isEmpty {
                PlaylistHeader(title: LibrarySection.downloaded.title, trackIDs: trackIDs, session: session)
                    .collapsible(isShown: showsHeader, height: HeaderMetrics.height)
            }
            NumberedTrackList(trackIDs: trackIDs, session: session, sort: $sort, editing: nil) {
                ContentUnavailableView(
                    "No Downloads", systemImage: LibrarySection.downloaded.systemImage,
                    description: Text("Downloaded songs play without a connection. Download a song from its menu, or a whole album or playlist with the download button.")
                )
                .symbolDrawing()
            }
        }
        .environment(\.offersPlaylistHeader, true)
        .animation(CollapsibleHeader.motion, value: showsHeader)
        .task(id: Inputs(revision: session.content.revision, downloaded: downloaded)) {
            let arranged = await Self.arrange(session.content.tracks, downloaded: downloaded)
            guard !Task.isCancelled else { return }
            trackIDs = arranged
        }
    }

    @concurrent
    private nonisolated static func arrange(_ tracks: [TrackRow], downloaded: Set<String>) async -> [String] {
        tracks.filter { downloaded.contains($0.id) }.sorted(using: TrackSort(.album)).map(\.id)
    }
}
#endif
