import Foundation
import Observation

@Observable
public final class WhatsNew {
    public nonisolated struct Notes: Sendable, Hashable, Identifiable {
        public let version: String
        public let sections: [Changelog.Section]

        public var id: String { version }
    }

    private var pending: Notes?

    @ObservationIgnored private let changelog: Changelog
    @ObservationIgnored private let version: String
    @ObservationIgnored private let defaults: UserDefaults

    public init(
        changelog: Changelog = .bundled, version: String = AppProfile.version, defaults: UserDefaults = AppProfile.defaults
    ) {
        self.changelog = changelog
        self.version = version
        self.defaults = defaults
    }

    public var notes: Notes? {
        get { pending }
        set {
            pending = newValue
            if newValue == nil { defaults.set(version, forKey: SettingsKey.whatsNewVersion) }
        }
    }

    public func update(for stage: AppModel.Stage) {
        let seen = defaults.string(forKey: SettingsKey.whatsNewVersion) ?? ""
        switch stage {
        case .launching:
            break
        case .needsSetup:
            if seen.isEmpty { notes = nil }
        case .ready:
            guard seen != version, pending == nil else { return }
            let entries = changelog.unseen(installed: version, lastSeen: seen).flatMap(\.entries)
            notes = entries.isEmpty ? nil : Notes(version: version, sections: Changelog.Section.grouping(entries))
        }
    }
}
