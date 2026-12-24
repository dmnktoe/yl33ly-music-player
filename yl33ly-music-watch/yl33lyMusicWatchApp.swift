import SwiftUI
import WatchFeature

@main
struct yl33lyMusicWatchApp: App {
    @State private var model = WatchModel()

    var body: some Scene {
        WatchScene(model: model)
    }
}
