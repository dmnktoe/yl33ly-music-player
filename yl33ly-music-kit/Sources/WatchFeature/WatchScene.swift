#if os(watchOS)
import NowPlayingShare
import SwiftUI
import Tokens

public struct WatchScene: Scene {
    let model: WatchModel

    public init(model: WatchModel) {
        self.model = model
        model.start()
    }

    public var body: some Scene {
        WindowGroup {
            WatchRootView()
                .environment(model)
        }
        .backgroundTask(.watchConnectivity) { [model] in
            await model.receivePending()
        }
    }
}

struct WatchRootView: View {
    @Environment(WatchModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var navigator = WatchNavigator()
    @State private var didOpenPlayer = false

    var body: some View {
        NavigationStack(path: $navigator.path) {
            LibraryScreen()
                .navigationDestination(for: WatchRoute.self) { route in
                    switch route {
                    case .nowPlaying:
                        NowPlayingScreen()
                    case .queue:
                        QueueScreen()
                    case .playlists:
                        PlaylistsScreen()
                    case .stations:
                        StationsScreen()
                    case .collection(let collection, let title):
                        CollectionScreen(collection: collection, title: title)
                    }
                }
        }
        .environment(navigator)
        .tint(Palette.accent)
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            Task { await model.refresh() }
        }
        .onChange(of: model.player.isPlaying, initial: true) { _, isPlaying in
            guard isPlaying, !didOpenPlayer, navigator.path.isEmpty else { return }
            didOpenPlayer = true
            navigator.showPlayer()
        }
        .onOpenURL { url in
            if WidgetLink(url: url) == .nowPlaying { navigator.showPlayer() }
        }
    }
}
#endif
