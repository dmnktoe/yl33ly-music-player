#if os(watchOS)
import Observation
import WatchLink

enum WatchRoute: Hashable {
    case nowPlaying
    case queue
    case playlists
    case stations
    case collection(WatchCollection, title: String)
}

@Observable
final class WatchNavigator {
    var path: [WatchRoute] = []

    func open(_ route: WatchRoute) {
        guard path.last != route else { return }
        path.append(route)
    }

    func showPlayer() {
        path.removeAll { $0 == .nowPlaying || $0 == .queue }
        path.append(.nowPlaying)
    }
}
#endif
