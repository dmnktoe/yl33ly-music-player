import XCTest

final class WatchScreens: XCTestCase {
    @MainActor
    func testWatch() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        for _ in 0..<2 {
            app.launch()
            XCTAssertTrue(app.find("Recently Played").waitForExistence(timeout: 120), app.debugDescription)
            Camera.pause(60)
        }
        try Camera.take("watch-library")
        let favorites = app.find("Favorites")
        for _ in 0..<30 where !(favorites.exists && favorites.isHittable && favorites.frame.midY < app.frame.height * 0.5) {
            app.scroll(by: 0.15)
        }
        Camera.pause(3)
        try Camera.take("watch-lists")
        favorites.tap()
        let shuffle = app.find("Shuffle", in: .button)
        for _ in 0..<5 where !shuffle.waitForExistence(timeout: 30) {
            let again = app.find("Try Again", in: .button)
            if again.exists { again.tap() }
        }
        XCTAssertTrue(shuffle.exists, app.debugDescription)
        Camera.pause(15)
        try Camera.take("watch-favorites")
        app.navigationBars.buttons.firstMatch.tap()
        Camera.pause(2)
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Now Playing")).firstMatch.tap()
        Camera.pause(2)
        let pause = app.find("Pause", in: .button)
        for _ in 0..<5 where !pause.exists {
            app.tap("Play", in: .button)
            _ = pause.waitForExistence(timeout: 20)
        }
        XCTAssertTrue(pause.exists, app.debugDescription)
        Camera.pause(8)
        try Camera.take("watch-player")
    }
}

@MainActor
private extension XCUIApplication {
    func scroll(by share: CGFloat) {
        let start = coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
        let end = coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7 - share))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
    }
}
