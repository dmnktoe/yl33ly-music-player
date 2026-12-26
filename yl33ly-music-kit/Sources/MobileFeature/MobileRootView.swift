#if os(iOS)
import Foundation
import NowPlayingShare
import yl33lyMusicCore
import SwiftUI

struct MobileRootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingsKey.syncOnActivate) private var syncOnActivate = true
    @State private var widgetLink: WidgetLink?
    @State private var sceneID = UUID()

    var body: some View {
        Group {
            switch app.stage {
            case .launching:
                ProgressView()
            case .needsSetup:
                SignInView()
            case .ready:
                if let session = app.session {
                    MainTabView(session: session, widgetLink: $widgetLink)
                        .modelContainer(session.library.container)
                        .id(session.library.location.serverID)
                }
            }
        }
        .task { await app.start() }
        .whatsNewSheet(stage: app.stage)
        .onChange(of: HomeScreenActions.Inputs(session: app.session), initial: true) {
            HomeScreenActions.shared.publish(session: app.session)
        }
        .onOpenURL { url in
            widgetLink = WidgetLink(url: url)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            RemoteControl.shared.setForeground(phase != .background, scene: sceneID)
            if phase == .active, app.stage == .launching { Task { await app.start() } }
            if phase == .active, syncOnActivate { app.refreshIfStale() }
            if phase == .background { BackgroundRefresh.schedule() }
        }
    }
}
#endif

