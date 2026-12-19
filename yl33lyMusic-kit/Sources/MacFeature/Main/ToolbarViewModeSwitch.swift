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
            browse($albums, section: .albums)
        case .compilations:
            browse($compilations, section: .compilations)
        case .artists:
            browse($artists, section: .artists)
        case .genres:
            browse($genres, section: .genres)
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
        let selected: MusicViewMode? = available.contains(mode.wrappedValue) ? mode.wrappedValue : nil
        return GlassEffectContainer(spacing: Spacing.s) {
            if expanded {
                HStack(spacing: 0) {
                    ForEach(MusicViewMode.allCases) { item in
                        Button {
                            mode.wrappedValue = item
                        } label: {
                            Label(title(item), systemImage: item.systemImage)
                                .foregroundStyle(selected == item ? Palette.accent : Color.primary)
                        }
                        .buttonStyle(PlayerToolbarButtonStyle(selected: selected == item))
                        .disabled(!available.contains(item))
                        .help(title(item))
                        .accessibilityAddTraits(selected == item ? .isSelected : [])
                    }
                }
                .padding(.horizontal, PlayerToolbarMetrics.groupInset)
                .glassEffect(.regular, in: .capsule)
                .glassEffectID("modes", in: glass)
                .glassEffectTransition(.matchedGeometry)
            } else {
                Button("View", systemImage: "slider.horizontal.3") { showingModes.toggle() }
                    .buttonStyle(PlayerToolbarButtonStyle(standalone: true))
                    .disabled(available.isEmpty)
                    .help("View")
                    .glassEffect(.regular, in: .circle)
                    .glassEffectID("menu", in: glass)
                    .glassEffectTransition(.matchedGeometry)
                    .popover(isPresented: $showingModes) {
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            ForEach(MusicViewMode.allCases) { item in
                                Button {
                                    mode.wrappedValue = item
                                    showingModes = false
                                } label: {
                                    HStack {
                                        Label(title(item), systemImage: item.systemImage)
                                            .labelStyle(.titleAndIcon)
                                        Spacer()
                                        if selected == item {
                                            Image(systemName: "checkmark").fontWeight(.semibold)
                                        }
                                    }
                                    .padding(Spacing.s)
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(selected == item ? Palette.accent : Color.primary)
                                .modifier(ToolbarHover())
                                .disabled(!available.contains(item))
                                .accessibilityAddTraits(selected == item ? .isSelected : [])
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

    private func browse(_ mode: Binding<BrowseViewMode>, section: BrowseSection) -> some View {
        let options: [MusicViewMode: BrowseViewMode] = section.albumDisplaySection == nil
            ? [.list: .list, .grid: .grid]
            : [.list: .compactList, .albumList: .list, .grid: .grid, .coverFlow: .coverFlow]
        let slot = Binding<MusicViewMode>(
            get: { options.first { $0.value == mode.wrappedValue }?.key ?? .grid },
            set: { if let value = options[$0] { mode.wrappedValue = value } }
        )
        return modeMenu(slot, available: Set(options.keys)) { item in
            options[item].map { section.title($0) } ?? item.title
        }
    }
}
#endif
