#if os(iOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ListsScreen: View {
    let session: AppModel.Session

    @Environment(\.horizontalSizeClass) private var sizeClass
    @AppStorage(SettingsKey.mobileRowDensity) private var density = TrackLabelStyle.Density.regular
    @AppStorage(SettingsKey.mobileRowSubtitle) private var subtitle = TrackLabelStyle.Subtitle.artistAndAlbum
    @AppStorage(SettingsKey.mobileRowArtwork) private var showsArtwork = true
    @AppStorage(SettingsKey.mobileRowDuration) private var showsDuration = true
    @AppStorage(SettingsKey.mobileRowFavorite) private var showsFavorite = true
    @AppStorage(SettingsKey.mobileRowSeparators) private var showsSeparators = true
    @AppStorage(SettingsKey.mobileAlbumColumns) private var compactColumns = GridColumns.automatic
    @AppStorage(SettingsKey.mobileAlbumColumnsRegular) private var regularColumns = GridColumns.automatic
    @AppStorage(SettingsKey.mobileTileTitles) private var showsTileTitles = true
    @AppStorage(SettingsKey.mobileAlbumLayout) private var albumLayout = CollectionLayout.grid
    @AppStorage(SettingsKey.mobilePlaylistLayout) private var playlistLayout = CollectionLayout.grid
    @AppStorage(SettingsKey.mobileArtistLayout) private var artistLayout = CollectionLayout.list
    @AppStorage(SettingsKey.mobileGenreLayout) private var genreLayout = CollectionLayout.grid
    @AppStorage(SettingsKey.showFeaturedOnlyArtists, store: AppProfile.defaults) private var showFeaturedOnlyArtists = true

    var body: some View {
        Form {
            songSection
            gridSection
        }
        .navigationTitle("Lists and Grids")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Songs

    private var songSection: some View {
        Section {
            if let sample {
                TrackLabel(track: sample, covers: session.covers)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .animation(Motion.standard, value: rowStyleSignature)
            }
            Picker("Row Height", selection: $density) {
                Text("Compact").tag(TrackLabelStyle.Density.compact)
                Text("Standard").tag(TrackLabelStyle.Density.regular)
                Text("Spacious").tag(TrackLabelStyle.Density.spacious)
            }
            Picker("Second Line", selection: $subtitle) {
                Text("Artist").tag(TrackLabelStyle.Subtitle.artist)
                Text("Artist and Album").tag(TrackLabelStyle.Subtitle.artistAndAlbum)
                Text("None").tag(TrackLabelStyle.Subtitle.none)
            }
            Toggle("Covers", isOn: $showsArtwork)
            Toggle("Duration", isOn: $showsDuration)
            Toggle("Favorite Heart", isOn: $showsFavorite)
            Toggle("Separators", isOn: $showsSeparators)
        } header: {
            Text("Song Lists")
        } footer: {
            Text("Albums always number their songs.")
        }
    }

    private var sample: TrackRow? {
        let tracks = session.content.tracks
        return tracks.first { $0.coverArt != nil && $0.isStarred } ?? tracks.first { $0.coverArt != nil } ?? tracks.first
    }

    private var rowStyleSignature: [String] {
        [density.rawValue, subtitle.rawValue, "\(showsArtwork)", "\(showsDuration)", "\(showsFavorite)"]
    }

    // MARK: - Grids

    private var gridSection: some View {
        Section {
            Picker("Columns", selection: sizeClass == .regular ? $regularColumns : $compactColumns) {
                Text("Automatic").tag(GridColumns.automatic)
                ForEach(sizeClass == .regular ? GridColumns.regularChoices : GridColumns.compactChoices, id: \.self) { count in
                    Text(count, format: .number).tag(count)
                }
            }
            Toggle("Titles Below Tiles", isOn: $showsTileTitles)
            layoutPicker("Albums", selection: $albumLayout)
            layoutPicker("Playlists", selection: $playlistLayout)
            layoutPicker("Artists", selection: $artistLayout)
            layoutPicker("Genres", selection: $genreLayout)
            Toggle("Show artists with only guest appearances", isOn: $showFeaturedOnlyArtists)
        } header: {
            Text("Grids")
        } footer: {
            Text("Albums, playlists, artists and genres open in the chosen view. The button on each page still switches it.")
        }
    }

    private func layoutPicker(_ title: LocalizedStringKey, selection: Binding<CollectionLayout>) -> some View {
        Picker(title, selection: selection) {
            ForEach(CollectionLayout.allCases) { layout in
                Label(layout.title, systemImage: layout.systemImage).tag(layout)
            }
        }
    }
}
#endif
