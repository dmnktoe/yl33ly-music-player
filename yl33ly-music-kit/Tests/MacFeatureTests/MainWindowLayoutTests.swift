#if os(macOS)
import SwiftUI
import Testing
@testable import MacFeature

@MainActor
@Suite("Main window layout")
struct MainWindowLayoutTests {
    @Test("Columns count as measured only once a real width arrives", arguments: [0, -1, CGFloat.nan, CGFloat.infinity])
    func unusableWidth(width: CGFloat) {
        let layout = MainWindowLayout()
        layout.update(detailWidth: width)
        #expect(!layout.isMeasured)
    }

    @Test("The first real width sets the columns", arguments: [400, 900, 1600, 2400] as [CGFloat])
    func measuredWidth(width: CGFloat) {
        let layout = MainWindowLayout()
        layout.update(detailWidth: width)
        #expect(layout.isMeasured)
        #expect(layout.homeColumns == HomeView.Columns(width: width))
    }
}
#endif
