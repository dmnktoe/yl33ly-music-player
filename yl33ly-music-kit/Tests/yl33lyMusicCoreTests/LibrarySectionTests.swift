import Testing
@testable import yl33lyMusicCore

@MainActor
struct LibrarySectionTests {
    @Test func everySectionIsRestoredInTheSidebar() {
        for section in LibrarySection.allCases {
            #expect(SidebarItem(storageKey: section.sidebarItem.storageKey) == section.sidebarItem)
        }
    }
}
