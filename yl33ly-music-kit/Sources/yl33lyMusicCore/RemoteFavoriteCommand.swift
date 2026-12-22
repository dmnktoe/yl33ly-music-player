import Foundation

nonisolated struct RemoteFavoriteItem: Equatable, Sendable {
    let id: String
    let starred: Bool

    func requestedChange(for targetID: String, negative: Bool) -> Bool? {
        let desired = !negative
        guard id == targetID, starred != desired else { return nil }
        return desired
    }
}

#if os(iOS)
import MediaPlayer
import Observation

/// Owns only the Like command. Dislike would express a different preference.
@MainActor
final class RemoteFavoriteCommand {
    private let command = MPRemoteCommandCenter.shared().likeCommand
    private let current: @MainActor () -> RemoteFavoriteItem?
    private let save: @MainActor (String, Bool) -> Void
    private var target: Any?
    private var trackID: String?
    private var generation = 0
    private var stopped = false

    init(current: @escaping @MainActor () -> RemoteFavoriteItem?,
         save: @escaping @MainActor (String, Bool) -> Void) {
        self.current = current
        self.save = save
        command.localizedTitle = String(localized: "Favorite")
        observe()
    }

    func unregister() {
        stopped = true
        update(nil)
    }

    private func observe() {
        guard !stopped else { return }
        // Read the live library row, including optimistic edits and reloads after failure.
        let item = withObservationTracking {
            current()
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
        update(item)
    }

    private func update(_ item: RemoteFavoriteItem?) {
        if trackID != item?.id {
            generation += 1
            if let target { command.removeTarget(target) }
            target = nil
            trackID = item?.id
            if let id = item?.id {
                target = register(id: id, generation: generation)
            }
        }
        command.isActive = item?.starred ?? false
        command.isEnabled = item != nil
    }

    // MediaPlayer may invoke the callback off the main actor. Bind the target
    // to this track before dispatching and reject events from an old session.
    private func register(id: String, generation: Int) -> Any {
        command.addTarget { @Sendable [weak self] event in
            guard let event = event as? MPFeedbackCommandEvent else { return .commandFailed }
            let negative = event.isNegative
            Task { @MainActor in
                guard let self, !self.stopped, self.generation == generation,
                      let change = self.current()?.requestedChange(for: id, negative: negative) else { return }
                self.save(id, change)
            }
            return .success
        }
    }
}
#endif
