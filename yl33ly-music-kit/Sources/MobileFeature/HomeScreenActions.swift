#if os(iOS)
import LibraryStore
import Observation
import SwiftUI
import UIKit
import yl33lyMusicCore

// SwiftUI owns the window; UIKit supplies the shortcut lifecycle callbacks.
@MainActor
public final class HomeScreenAppDelegate: NSObject, UIApplicationDelegate {
    public func application(
        _ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = connectingSceneSession.configuration
        if connectingSceneSession.role == .windowApplication {
            configuration.delegateClass = HomeScreenSceneDelegate.self
        }
        return configuration
    }
}

@MainActor
final class HomeScreenSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        if let item = options.shortcutItem { _ = HomeScreenActions.shared.receive(item) }
    }

    func windowScene(
        _ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(HomeScreenActions.shared.receive(shortcutItem))
    }
}

@MainActor
@Observable
final class HomeScreenActions {
    static let shared = HomeScreenActions()

    enum Kind: String {
        case search = "dev.yl33ly.Music.quick.search"
        case latestRelease = "dev.yl33ly.Music.quick.latestRelease"
        case continueListening = "dev.yl33ly.Music.quick.continueListening"
        case shuffleFavorites = "dev.yl33ly.Music.quick.shuffleFavorites"
    }

    struct Request: Equatable {
        let id = UUID()
        let kind: Kind
        let serverID: String?
        let itemID: String?
    }

    struct Inputs: Equatable {
        let serverID: String?
        let revision: Int?
        let track: TrackRow?
        let radioActive: Bool

        init(session: AppModel.Session?) {
            serverID = session?.library.location.serverID
            revision = session?.content.revision
            track = session?.playback.track
            radioActive = session?.radio.station != nil
        }
    }

    private(set) var pending: Request?
    @ObservationIgnored private var claimed: UUID?

    func receive(_ item: UIApplicationShortcutItem) -> Bool {
        guard let kind = Kind(rawValue: item.type) else { return false }
        let serverID = item.userInfo?["serverID"] as? String
        let itemID = item.userInfo?["itemID"] as? String
        guard kind == .search || serverID != nil else { return false }
        guard kind != .latestRelease && kind != .continueListening || itemID != nil else { return false }
        pending = Request(kind: kind, serverID: serverID, itemID: itemID)
        return true
    }

    func claim(_ request: Request) -> Bool {
        guard pending == request, claimed != request.id else { return false }
        claimed = request.id
        return true
    }

    func finish(_ request: Request) {
        if pending == request { pending = nil }
        if claimed == request.id { claimed = nil }
    }

    func publish(session: AppModel.Session?) {
        guard let session, session.content.isLoaded else {
            // Preserve persisted shortcuts while the current account is loading.
            if session == nil { UIApplication.shared.shortcutItems = [] }
            return
        }
        let serverID = session.library.location.serverID
        var items: [UIApplicationShortcutItem] = []
        // The local album index exposes release year, not a full release date.
        // Date added is only a deterministic tie-breaker within that year.
        if let album = session.content.albums.filter({ $0.year > 0 && $0.songCount > 0 }).max(by: {
            ($0.year, $0.dateAdded ?? .distantPast, $0.id) < ($1.year, $1.dateAdded ?? .distantPast, $1.id)
        }) {
            items.append(item(.latestRelease, title: album.name.isEmpty ? String(localized: "Latest Release") : album.name,
                              subtitle: album.artist, symbol: "sparkles", serverID: serverID, itemID: album.id))
        }
        if let track = session.playback.track, session.radio.station == nil {
            items.append(item(.continueListening, title: String(localized: "Continue Listening"),
                              subtitle: [track.title, track.artist].filter { !$0.isEmpty }.joined(separator: " · "),
                              symbol: "play.circle", serverID: serverID, itemID: track.id))
        }
        if session.content.tracks.contains(where: \.isStarred) {
            items.append(item(.shuffleFavorites, title: String(localized: "Shuffle Favorites"),
                              subtitle: nil, symbol: "shuffle", serverID: serverID, itemID: nil))
        }
        UIApplication.shared.shortcutItems = items
    }

    private func item(
        _ kind: Kind, title: String, subtitle: String?, symbol: String, serverID: String, itemID: String?
    ) -> UIApplicationShortcutItem {
        var info: [String: NSSecureCoding] = ["serverID": serverID as NSString]
        if let itemID { info["itemID"] = itemID as NSString }
        return UIApplicationShortcutItem(type: kind.rawValue, localizedTitle: title, localizedSubtitle: subtitle,
                                         icon: UIApplicationShortcutIcon(systemImageName: symbol), userInfo: info)
    }
}
#endif
