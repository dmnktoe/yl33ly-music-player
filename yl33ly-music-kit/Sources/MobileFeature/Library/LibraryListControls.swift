#if os(iOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

nonisolated protocol SortOption: CaseIterable, Identifiable, RawRepresentable<String> where AllCases: RandomAccessCollection {
    var title: String { get }
}

extension AlbumGridScreen.Order: SortOption {}
extension TrackListScreen.Order: SortOption {}
extension FavoritesArrangement.Order: SortOption {}

struct SortPicker<Option: SortOption>: View {
    @Binding var selection: String
    let options: Option.Type

    var body: some View {
        Picker("Sort By", systemImage: SortMenu<Option>.systemImage, selection: $selection) {
            ForEach(options.allCases) { option in
                Text(option.title).tag(option.rawValue)
            }
        }
    }
}

struct SortMenu<Option: SortOption>: View {
    @Binding var selection: String
    let options: Option.Type

    static var systemImage: String { "line.3.horizontal.decrease" }

    var body: some View {
        Menu("Sort", systemImage: Self.systemImage) {
            SortPicker(selection: $selection, options: options)
        }
    }
}

struct ShuffleToolbarButton: View {
    let playback: Playback
    let trackIDs: () -> [String]

    var body: some View {
        Button("Shuffle", systemImage: "shuffle") { playback.playShuffled(trackIDs()) }
    }
}

struct LibraryEmptyState: View {
    let query: String
    let title: LocalizedStringKey
    let systemImage: String
    var description: LocalizedStringKey?

    var body: some View {
        if query.trimmingCharacters(in: .whitespaces).isEmpty {
            ContentUnavailableView(title, systemImage: systemImage, description: description.map { Text($0) })
                .symbolDrawing()
        } else {
            ContentUnavailableView.search(text: query)
        }
    }
}

struct LibraryRow<Artwork: View>: View {
    let title: String
    @ViewBuilder let artwork: Artwork

    var body: some View {
        HStack(spacing: Spacing.m) {
            artwork
                .frame(width: CoverMetric.row, height: CoverMetric.row)
            Text(verbatim: title)
                .lineLimit(1)
        }
    }
}

struct GenreGrid: View {
    let genres: [GenreTile]

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        LazyVGrid(
            columns: GridColumns.items(sizeClass == .regular ? Self.regularColumns : Self.compactColumns, spacing: Spacing.m),
            spacing: Spacing.m
        ) {
            ForEach(genres) { genre in
                NavigationLink(value: MobileRoute.genre(genre.name)) {
                    GenreTileView(genre: genre)
                }
                .buttonStyle(PressStyle())
            }
        }
    }

    private static let compactColumns = 2
    private static let regularColumns = 4
}

extension View {
    @ViewBuilder
    func librarySearch(_ query: Binding<String>, prompt: LocalizedStringKey?) -> some View {
        if let prompt {
            searchable(text: query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(prompt))
                .autocorrectionDisabled()
        } else {
            self
        }
    }
}
#endif
