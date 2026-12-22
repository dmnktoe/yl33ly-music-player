import Testing
@testable import yl33lyMusicCore

@Suite("Playlist names")
@MainActor
struct PlaylistNameTests {
    @Test("A free name is taken as it is")
    func free() {
        #expect(PlaylistsModel.unusedName(like: " Blue Monday ", taken: ["Other"]) == "Blue Monday")
    }

    @Test("A taken name gets the next free number")
    func taken() {
        #expect(PlaylistsModel.unusedName(like: "Blue Monday", taken: ["Blue Monday", "Blue Monday 2"]) == "Blue Monday 3")
    }

    @Test("A track without a title still gets a name")
    func empty() {
        #expect(PlaylistsModel.unusedName(like: "", taken: []) == PlaylistsModel.untitled)
    }
}
