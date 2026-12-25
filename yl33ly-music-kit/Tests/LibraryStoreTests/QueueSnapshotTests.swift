import Foundation
import Testing
@testable import LibraryStore

@Suite("Saved play queue")
struct QueueSnapshotTests {
    private let savedAt = Date(timeIntervalSince1970: 1_800_000_000)

    private func snapshot(
        _ trackIDs: [String], source: [String]? = nil, current: Int?, position: TimeInterval = 42
    ) -> QueueSnapshot {
        QueueSnapshot(
            trackIDs: trackIDs, sourceTrackIDs: source, currentIndex: current, position: position,
            isShuffled: source != nil, repeatMode: "all", savedAt: savedAt
        )
    }

    // MARK: - Leaving out tracks that are gone

    @Test("Tracks no longer in the library are dropped; the current one keeps its position")
    func dropsMissing() throws {
        let kept = try #require(snapshot(["a", "x", "b", "c"], current: 2).keeping { $0 != "x" })
        #expect(kept.trackIDs == ["a", "b", "c"])
        #expect(kept.currentIndex == 1)
        #expect(kept.currentTrackID == "b")
        #expect(kept.position == 42)
        #expect(kept.repeatMode == "all")
    }

    @Test("If the current track is gone, the next one becomes current, from its start")
    func currentGone() throws {
        let kept = try #require(snapshot(["a", "b", "c", "d"], current: 1).keeping { $0 != "b" && $0 != "c" })
        #expect(kept.trackIDs == ["a", "d"])
        #expect(kept.currentTrackID == "d")
        #expect(kept.position == 0)
    }

    @Test("If nothing remains after the current track, the last remaining one becomes current")
    func nothingAfter() throws {
        let kept = try #require(snapshot(["a", "b", "c"], current: 2).keeping { $0 == "a" })
        #expect(kept.trackIDs == ["a"])
        #expect(kept.currentIndex == 0)
        #expect(kept.position == 0)
    }

    @Test("Nothing left means nothing to restore")
    func nothingLeft() {
        #expect(snapshot(["a", "b"], current: 0).keeping { _ in false } == nil)
    }

    @Test("The source order of a shuffled queue loses the same tracks")
    func shuffledSource() throws {
        let saved = snapshot(["c", "x", "a", "b"], source: ["a", "b", "c", "x"], current: 0)
        let kept = try #require(saved.keeping { $0 != "x" })
        #expect(kept.trackIDs == ["c", "a", "b"])
        #expect(kept.sourceTrackIDs == ["a", "b", "c"])
        #expect(kept.isShuffled)
    }

    // MARK: - Device or server

    @Test("The server's queue wins only if it is newer and not what this device last synced")
    func prefersServer() {
        let local = snapshot(["a"], current: 0)
        let later = savedAt.addingTimeInterval(60)
        let earlier = savedAt.addingTimeInterval(-60)
        let other = QueueFingerprint(trackIDs: ["b", "c"], currentTrackID: "c", positionMilliseconds: 5000)
        let own = QueueFingerprint(trackIDs: ["a"], currentTrackID: "a", positionMilliseconds: 41_000)
        func prefers(
            _ local: QueueSnapshot?, _ server: QueueFingerprint?, _ changed: Date?, lastSynced: QueueFingerprint? = own
        ) -> Bool {
            QueueSnapshot.prefersServer(local: local, server: server, serverChanged: changed, lastSynced: lastSynced)
        }
        #expect(prefers(local, other, later))
        #expect(!prefers(local, other, earlier))
        #expect(!prefers(local, own, later))
        #expect(!prefers(local, other, later, lastSynced: other))
        #expect(!prefers(local, nil, later))
        #expect(!prefers(local, other, nil))
        #expect(prefers(nil, other, earlier))
        #expect(prefers(snapshot([], current: nil), other, earlier, lastSynced: nil))
    }

    @Test("A server queue equal to the device's own is nothing new, whoever saved it")
    func sameAsLocal() {
        let local = snapshot(["a", "b"], current: 1)
        let later = savedAt.addingTimeInterval(60)
        #expect(!QueueSnapshot.prefersServer(
            local: local, server: local.serverFingerprint, serverChanged: later, lastSynced: nil
        ))
        let moved = snapshot(["a", "b"], current: 1, position: 43)
        #expect(QueueSnapshot.prefersServer(
            local: local, server: moved.serverFingerprint, serverChanged: later, lastSynced: nil
        ))
    }

    @Test("The fingerprint follows the tracks, the current one and the position, and matches the server's answer")
    func fingerprint() {
        let base = snapshot(["a", "b", "c"], current: 1, position: 61.501)
        #expect(base.positionMilliseconds == 61_501)
        #expect(base.serverFingerprint == QueueFingerprint(trackIDs: ["a", "b", "c"], currentTrackID: "b", positionMilliseconds: 61_501))
        #expect(base.serverFingerprint != snapshot(["a", "b", "c"], current: 2, position: 61.501).serverFingerprint)
        #expect(base.serverFingerprint != snapshot(["a", "c", "b"], current: 2, position: 61.501).serverFingerprint)
        #expect(base.serverFingerprint != snapshot(["a", "b", "c"], current: 1, position: 61.502).serverFingerprint)
        #expect(base.serverFingerprint == snapshot(["a", "b", "c"], source: ["c", "b", "a"], current: 1, position: 61.501).serverFingerprint)

        let returned = QueueSnapshot(
            serverTrackIDs: ["a", "b", "c"], currentTrackID: "b", positionMilliseconds: 61_501, changed: savedAt,
            isShuffled: false, repeatMode: "off"
        )
        #expect(returned.serverFingerprint == base.serverFingerprint)
        #expect(QueueFingerprint(digest: base.serverFingerprint.digest) == base.serverFingerprint)
    }

    @Test("A server queue becomes a snapshot with the device's shuffle and repeat")
    func fromServer() {
        let server = QueueSnapshot(
            serverTrackIDs: ["a", "b", "c"], currentTrackID: "b", positionMilliseconds: 61_500, changed: savedAt,
            isShuffled: true, repeatMode: "one"
        )
        #expect(server.currentIndex == 1)
        #expect(server.position == 61.5)
        #expect(server.sourceTrackIDs == nil)
        #expect(server.isShuffled)
        #expect(server.repeatMode == "one")
        #expect(server.savedAt == savedAt)

        let unknownCurrent = QueueSnapshot(
            serverTrackIDs: ["a", "b"], currentTrackID: "z", positionMilliseconds: 5000, changed: savedAt,
            isShuffled: false, repeatMode: "off"
        )
        #expect(unknownCurrent.currentIndex == 0)
        #expect(unknownCurrent.position == 0)
    }

    // MARK: - What goes to the server

    @Test("A long queue goes to the server as a window around the current track")
    func serverWindow() {
        let ids = (0..<5000).map { "t\($0)" }
        let window = snapshot(ids, current: 3000).serverWindow(limit: 1000)
        #expect(window.trackIDs.count == 1000)
        #expect(window.trackIDs.first == "t2900")
        #expect(window.currentTrackID == "t3000")

        let nearEnd = snapshot(ids, current: 4990).serverWindow(limit: 1000)
        #expect(nearEnd.trackIDs.last == "t4999")
        #expect(nearEnd.trackIDs.count == 1000)

        let short = snapshot(["a", "b"], current: 1).serverWindow(limit: 1000)
        #expect(short.trackIDs == ["a", "b"])
        #expect(short.currentTrackID == "b")
    }

    // MARK: - The file

    @Test("Saved and read back unchanged; an empty queue removes the file")
    func file() throws {
        let root = URL.temporaryDirectory.appending(path: "yl33lyMusicTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let file = QueueSnapshotFile(url: root.appending(path: "playqueue.json"))
        #expect(file.load() == nil)

        let saved = snapshot(["c", "a", "b"], source: ["a", "b", "c"], current: 1)
        #expect(file.save(saved))
        #expect(file.load() == saved)

        #expect(file.save(snapshot([], current: nil)))
        #expect(!FileManager.default.fileExists(atPath: file.url.path(percentEncoded: false)))
        #expect(file.load() == nil)
    }

    @Test("The file lives next to the server's mirror")
    func location() {
        let location = LibraryLocation(
            serverID: "abc", supportDirectory: URL(filePath: "/tmp/yl33lyMusic/abc"), cachesDirectory: URL(filePath: "/tmp/caches/abc")
        )
        #expect(QueueSnapshotFile(location: location).url.lastPathComponent == "playqueue.json")
        #expect(QueueSnapshotFile(location: location).url.deletingLastPathComponent().lastPathComponent == "abc")
    }
}

