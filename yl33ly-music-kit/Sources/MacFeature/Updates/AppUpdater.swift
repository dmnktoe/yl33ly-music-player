#if os(macOS)
import yl33lyMusicCore
import Sparkle
import SwiftUI

@Observable
final class AppUpdater {
    static let shared = AppUpdater()

    @ObservationIgnored private let controller: SPUStandardUpdaterController?
    @ObservationIgnored private let findings = UpdateFindings()
    @ObservationIgnored private var observation: NSKeyValueObservation?

    private(set) var canCheck = false
    private(set) var newVersion: String?

    var isAvailable: Bool { controller != nil }

    var checksAutomatically: Bool {
        get { controller?.updater.automaticallyChecksForUpdates ?? false }
        set { controller?.updater.automaticallyChecksForUpdates = newValue }
    }

    private init() {
        guard Self.isConfigured, AppProfile.name == nil else {
            controller = nil
            return
        }
        let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: findings, userDriverDelegate: nil)
        self.controller = controller
        findings.report = { [weak self] in self?.newVersion = $0 }
        observation = controller.updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
            let value = updater.canCheckForUpdates
            Task { @MainActor in self?.canCheck = value }
        }
    }

    func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }

    func lookForUpdate() {
        guard let updater = controller?.updater, updater.automaticallyChecksForUpdates, !updater.sessionInProgress else { return }
        updater.checkForUpdateInformation()
    }

    private static var isConfigured: Bool {
        let info = Bundle.main.infoDictionary ?? [:]
        let feed = (info["SUFeedURL"] as? String) ?? ""
        let key = (info["SUPublicEDKey"] as? String) ?? ""
        return URL(string: feed)?.scheme == "https" && !key.isEmpty
    }
}

private final class UpdateFindings: NSObject, SPUUpdaterDelegate {
    var report: (String?) -> Void = { _ in }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        report(item.displayVersionString)
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: any Error) {
        report(nil)
    }
}

struct UpdateCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .help) {
            Button("Release Notes") { openWindow(id: ReleaseNotesWindow.id) }
        }
    }
}
#endif

