#if os(iOS)
import Foundation
import Observation
import RemoteLink

@Observable
final class RemoteDevice: Identifiable {
    let id: String
    let name: String

    private(set) var isReady = false
    private var state = RemoteState.idle
    private var prediction: RemoteState?

    var shown: RemoteState { prediction ?? state }
    var player: RemotePlayer { shown.player }

    private let channel: RemoteChannel
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var waiting: [Int: CheckedContinuation<RemoteReply, Never>] = [:]
    @ObservationIgnored private var lastRequestID = 0
    @ObservationIgnored private var pending = 0
    @ObservationIgnored private var isClosed = false

    init(host: RemoteBrowser.Host, key: RemoteKey) {
        id = host.id
        name = host.name
        channel = RemoteChannel(host: host, key: key)
    }

    func start(
        onChange: @escaping @MainActor (RemoteDevice, _ wasPlaying: Bool) -> Void,
        onClose: @escaping @MainActor (RemoteDevice) -> Void
    ) {
        guard task == nil else { return }
        let channel = channel
        task = Task { [weak self] in
            for await event in channel.events {
                guard let self else { return }
                switch event {
                case .message(.player(let player)):
                    let wasPlaying = isReady && state.player.isPlaying
                    state = RemoteState(player: player, date: Date())
                    isReady = true
                    onChange(self, wasPlaying)
                case .message(.reply(let id, let reply)):
                    waiting.removeValue(forKey: id)?.resume(returning: reply)
                case .ready, .message, .closed:
                    break
                }
            }
            guard let self else { return }
            finish()
            onClose(self)
        }
        channel.start()
    }

    func close() {
        channel.close()
    }

    private func finish() {
        isClosed = true
        isReady = false
        prediction = nil
        let unanswered = waiting
        waiting = [:]
        for continuation in unanswered.values {
            continuation.resume(returning: .failed(.unreachable))
        }
    }

    // MARK: - Requests

    func send(_ command: RemoteCommand) {
        Task { await perform(command) }
    }

    @discardableResult
    func perform(_ command: RemoteCommand) async -> RemoteReply {
        guard isReady, !isClosed else { return .failed(.unreachable) }
        if command.changesPlayback {
            prediction = shown.predicting(command, at: Date())
        }
        pending += 1
        lastRequestID += 1
        let id = lastRequestID
        let reply = await withCheckedContinuation { continuation in
            waiting[id] = continuation
            channel.send(.request(id: id, command: command))
        }
        pending -= 1
        if case .player(let player) = reply {
            state = RemoteState(player: player, date: Date())
        }
        if pending == 0 { prediction = nil }
        return reply
    }

    func queue() async -> RemoteQueue? {
        guard case .queue(let queue) = await perform(.queue) else { return nil }
        return queue
    }
}
#endif
