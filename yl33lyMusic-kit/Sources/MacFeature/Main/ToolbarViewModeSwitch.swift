#if os(macOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ToolbarViewModeSwitch: View {
    let selection: SidebarItem
    let expanded: Bool
    @Namespace private var glass
    @State private var showingModes = false

    @AppStorage(SettingsKey.playlistCompactList, store: AppProfile.defaults) private var playlistCompactList = false
    @AppStorage(SettingsKey.musicViewMode) private var music = MusicViewMode.list
    @AppStorage(.artists) private var artists: BrowseViewMode
    @AppStorage(.genres) private var genres: BrowseViewMode
    @AppStorage(.albums) private var albums: BrowseViewMode
    @AppStorage(.compilations) private var compilations: BrowseViewMode

    var body: some View {
        switch selection {
        case .music:
            modeMenu($music, available: [.list, .albumList]) { $0.title }
        case .albums:
            browse($albums, section: .albums, list: .albumList, available: [.albumList, .grid, .coverFlow])
        case .compilations:
            browse($compilations, section: .compilations, list: .albumList, available: [.albumList, .grid, .coverFlow])
        case .artists:
            browse($artists, section: .artists, list: .list, available: [.list, .grid])
        case .genres:
            browse($genres, section: .genres, list: .list, available: [.list, .grid])
        case .home, .playlists, .radio:
            modeMenu(.constant(.grid), available: []) { $0.title }
        case .smart(.mostPlayed), .server:
            modeMenu(.constant(.list), available: []) { $0.title }
        case .playlist, .smartPlaylist, .smart:
            playlistMenu
        }
    }

    private var playlistMenu: some View {
        let mode = Binding<MusicViewMode>(
            get: { playlistCompactList ? .albumList : .list },
            set: { playlistCompactList = $0 == .albumList }
        )
        return modeMenu(mode, available: [.list, .albumList]) {
            $0 == .albumList ? String(localized: "Compact List") : $0.title
        }
    }

    private func modeMenu(
        _ mode: Binding<MusicViewMode>, available: Set<MusicViewMode>, title: @escaping (MusicViewMode) -> String
    ) -> some View {
        let items = MusicViewMode.allCases.filter { available.contains($0) }
        return GlassEffectContainer(spacing: Spacing.s) {
            if expanded && !items.isEmpty {
                HStack(spacing: 0) {
                    ForEach(items) { item in
                        Button(title(item), systemImage: item.systemImage) { mode.wrappedValue = item }
                            .buttonStyle(PlayerToolbarButtonStyle(selected: mode.wrappedValue == item))
                            .help(title(item))
                            .accessibilityAddTraits(mode.wrappedValue == item ? .isSelected : [])
                    }
                }
                .padding(.horizontal, PlayerToolbarMetrics.groupInset)
                .glassEffect(.regular, in: .capsule)
                .glassEffectID("modes", in: glass)
                .glassEffectTransition(.matchedGeometry)
            } else {
                Button("View", systemImage: "slider.horizontal.3") { showingModes.toggle() }
                    .buttonStyle(PlayerToolbarButtonStyle())
                    .disabled(items.isEmpty)
                    .help("View")
                    .glassEffect(.regular, in: .capsule)
                    .glassEffectID("menu", in: glass)
                    .glassEffectTransition(.matchedGeometry)
                    .popover(isPresented: $showingModes) {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            ForEach(items) { item in
                                Button {
                                    mode.wrappedValue = item
                                    showingModes = false
                                } label: {
                                    HStack {
                                        Label(title(item), systemImage: item.systemImage)
                                            .labelStyle(.titleAndIcon)
                                        Spacer()
                                        if mode.wrappedValue == item { Image(systemName: "checkmark") }
                                    }
                                    .padding(Spacing.s)
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .modifier(ToolbarHover())
                                .accessibilityAddTraits(mode.wrappedValue == item ? .isSelected : [])
                            }
                        }
                        .fixedSize()
                        .padding(Spacing.s)
                    }
            }
        }
        .onChange(of: expanded) { showingModes = false }
        .onChange(of: selection) { showingModes = false }
    }

    private func browse(
        _ mode: Binding<BrowseViewMode>, section: BrowseSection, list: MusicViewMode, available: Set<MusicViewMode>
    ) -> some View {
        let slot = Binding<MusicViewMode>(
            get: {
                switch mode.wrappedValue {
                case .grid: .grid
                case .coverFlow: available.contains(.coverFlow) ? .coverFlow : .grid
                case .list: list
                }
            },
            set: { slot in
                switch slot {
                case .grid: mode.wrappedValue = .grid
                case .coverFlow: mode.wrappedValue = .coverFlow
                case .list, .albumList: mode.wrappedValue = .list
                }
            }
        )
        return modeMenu(slot, available: available) { slot in
            switch slot {
            case .grid: return section.title(.grid)
            case .coverFlow: return section.title(.coverFlow)
            case .list, .albumList: return section.title(.list)
            }
        }
    }
}
#endif
