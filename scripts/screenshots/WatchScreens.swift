import XCTest

final class WatchScreens: XCTestCase {
    @MainActor
    func testWatch() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.find("Recently Played").waitForExistence(timeout: 120), app.debugDescription)
        Camera.pause(10)
        try Camera.take("watch-library")
        let favorites = app.find("Favorites", in: .button)
        for _ in 0..<6 where !(favorites.exists && favorites.isHittable && favorites.frame.midY < app.frame.height * 0.45) {
            app.swipeUp(velocity: .slow)
        }
        Camera.pause(3)
        try Camera.take("watch-lists")
        favorites.tap()
        Camera.pause(8)
        try Camera.take("watch-favorites")
        app.navigationBars.buttons.firstMatch.tap()
        Camera.pause(2)
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Now Playing")).firstMatch.tap()
        Camera.pause(2)
        app.tap("Play", in: .button)
        Camera.pause(8)
        try Camera.take("watch-player")
    }
}
