#if os(macOS)
import Testing
import yl33lyMusicCore
@testable import MacFeature

@MainActor
@Suite("Page history")
struct LibraryPageStackTests {
    private func stack(_ roots: SidebarItem...) -> LibraryPageStack {
        let stack = LibraryPageStack()
        for root in roots { stack.selectRoot(root) }
        return stack
    }

    @Test("Going back skips a playlist that was deleted")
    func skipsDeleted() {
        let pages = stack(.albums, .playlist("a"), .playlist("b"), .music)
        pages.forgetPlaylists(except: ["b"])
        #expect(pages.root == .music)
        #expect(pages.backHistory.map(\.root) == [.playlist("b"), .albums])
    }

    @Test("Neighbours that become the same page count once")
    func mergesNeighbours() {
        let pages = stack(.albums, .playlist("a"), .albums, .artists)
        pages.back()
        pages.forgetPlaylists(except: [])
        #expect(pages.root == .albums)
        #expect(!pages.canGoBack)
        #expect(pages.forwardHistory.map(\.root) == [.artists])
    }

    @Test("The deleted playlist on screen gives way to the songs")
    func replacesCurrent() {
        let pages = stack(.albums, .playlist("a"))
        pages.forgetPlaylists(except: [])
        #expect(pages.root == .music)
        #expect(pages.backHistory.map(\.root) == [.albums])
    }

    @Test("Without a deleted playlist nothing changes")
    func keepsHistory() {
        let pages = stack(.albums, .playlist("a"), .music)
        let entries = pages.entries
        pages.forgetPlaylists(except: ["a"])
        #expect(pages.entries == entries)
        #expect(pages.index == 2)
    }
}
#endif
