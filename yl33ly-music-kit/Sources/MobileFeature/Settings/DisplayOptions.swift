#if os(iOS)
import DesignSystem
import SwiftUI
import Tokens
import yl33lyMusicCore

struct DisplayOptions: ViewModifier {
    @AppStorage(SettingsKey.mobileRowDensity) private var density = TrackLabelStyle.Density.regular
    @AppStorage(SettingsKey.mobileRowSubtitle) private var subtitle = TrackLabelStyle.Subtitle.artistAndAlbum
    @AppStorage(SettingsKey.mobileRowArtwork) private var showsArtwork = true
    @AppStorage(SettingsKey.mobileRowDuration) private var showsDuration = true
    @AppStorage(SettingsKey.mobileRowFavorite) private var showsFavorite = true
    @AppStorage(SettingsKey.mobileRowSeparators) private var showsSeparators = true
    @AppStorage(SettingsKey.mobileTileTitles) private var showsTileTitles = true
    @AppStorage(SettingsKey.mobileAppearance) private var appearance = Appearance.system

    func body(content: Content) -> some View {
        content
            .tint(Palette.accent)
            .preferredColorScheme(appearance.colorScheme)
            .environment(
                \.trackLabelStyle,
                TrackLabelStyle(
                    density: density, subtitle: subtitle, showsArtwork: showsArtwork,
                    showsDuration: showsDuration, showsFavorite: showsFavorite
                )
            )
            .environment(\.showsRowSeparators, showsSeparators)
            .environment(\.showsTileTitles, showsTileTitles)
    }
}

extension EnvironmentValues {
    @Entry var showsRowSeparators = true
}

nonisolated enum CollectionLayout: String, CaseIterable, Identifiable, Sendable {
    case grid, list

    var id: Self { self }

    var title: String {
        switch self {
        case .grid: String(localized: "Grid")
        case .list: String(localized: "List")
        }
    }

    var systemImage: String {
        switch self {
        case .grid: "square.grid.2x2"
        case .list: "list.bullet"
        }
    }

    var toggled: Self { self == .grid ? .list : .grid }

    var toggleTitle: String {
        switch self {
        case .grid: String(localized: "Show as List")
        case .list: String(localized: "Show as Grid")
        }
    }
}

struct LayoutButton: View {
    @Binding var layout: CollectionLayout

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(layout.toggleTitle, systemImage: layout.toggled.systemImage) {
            withAnimation(reduceMotion ? nil : Motion.standard) { layout = layout.toggled }
        }
    }
}

enum GridColumns {
    static let automatic = 0
    static let compactChoices = [2, 3]
    static let regularChoices = [3, 4, 5, 6]

    static func items(_ count: Int, spacing: CGFloat) -> [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: spacing, alignment: .top), count: count)
    }
}

nonisolated enum LibraryPage: String, CaseIterable, Identifiable, Sendable {
    case playlists, albums, compilations, artists, songs, genres, radio, statistics, settings

    var id: Self { self }

    var title: String {
        switch self {
        case .playlists: String(localized: "Playlists")
        case .albums: String(localized: "Albums")
        case .compilations: String(localized: "Compilations")
        case .artists: String(localized: "Artists")
        case .songs: String(localized: "Songs")
        case .genres: String(localized: "Genres")
        case .radio: String(localized: "Radio")
        case .statistics: String(localized: "Statistics")
        case .settings: String(localized: "More")
        }
    }

    var systemImage: String {
        switch self {
        case .playlists: "music.note.list"
        case .albums: "square.stack"
        case .compilations: "person.2.crop.square.stack"
        case .artists: "music.mic"
        case .songs: "music.note"
        case .genres: "guitars"
        case .radio: "dot.radiowaves.left.and.right"
        case .statistics: "chart.bar.xaxis"
        case .settings: "ellipsis.circle"
        }
    }
}

nonisolated struct TabChoice: RawRepresentable, Equatable, Sendable {
    var pages: [LibraryPage]

    init(pages: [LibraryPage]) {
        var seen = Set<LibraryPage>()
        self.pages = Array(pages.filter { seen.insert($0).inserted }.prefix(Self.limit))
    }

    init?(rawValue: String) {
        let names = rawValue.split(separator: Self.separator)
        let hasMore = names.contains(Substring(LibraryPage.settings.rawValue))
        var pages: [LibraryPage] = []
        for name in names {
            let page = name == "favorites" && !hasMore ? .settings : LibraryPage(rawValue: String(name))
            guard let page, !pages.contains(page) else { continue }
            pages.append(page)
        }
        self.init(pages: pages)
    }

    var rawValue: String {
        pages.map(\.rawValue).joined(separator: String(Self.separator))
    }

    static let standard = TabChoice(pages: [.playlists, .settings])
    static let limit = 3
    static let compactLimit = 2

    private static let separator: Character = ","
}

nonisolated enum PlayerBackground: String, CaseIterable, Identifiable, Sendable {
    case colors, artwork, black

    var id: Self { self }
}

nonisolated enum Appearance: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark

    var id: Self { self }

    var title: String {
        switch self {
        case .system: String(localized: "Automatic")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension View {
    func displayOptions() -> some View {
        modifier(DisplayOptions())
    }
}
#endif
