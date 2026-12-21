import Testing
@testable import yl33lyMusicCore

@Suite("Remote favorites")
struct RemoteFavoriteTests {
    @Test("Like and its negative event set explicit states and ignore duplicate events")
    func feedback() {
        let plain = RemoteFavoriteItem(id: "a", starred: false)
        let favorite = RemoteFavoriteItem(id: "a", starred: true)
        #expect(plain.requestedChange(for: "a", negative: false) == true)
        #expect(favorite.requestedChange(for: "a", negative: true) == false)
        #expect(plain.requestedChange(for: "a", negative: true) == nil)
        #expect(favorite.requestedChange(for: "a", negative: false) == nil)
    }

    @Test("Queued actions cannot edit the next song")
    func changedTrack() {
        let current = RemoteFavoriteItem(id: "b", starred: false)
        #expect(current.requestedChange(for: "a", negative: false) == nil)
    }
}
