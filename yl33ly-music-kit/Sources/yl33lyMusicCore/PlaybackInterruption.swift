nonisolated struct PlaybackInterruption: Equatable, Sendable {
    private var resumesPlayback = false

    mutating func begin(isPlaying: Bool) {
        resumesPlayback = resumesPlayback || isPlaying
    }

    mutating func end(shouldResume: Bool, isPaused: Bool) -> Bool {
        defer { resumesPlayback = false }
        return shouldResume && resumesPlayback && isPaused
    }

    mutating func forget() {
        resumesPlayback = false
    }
}
