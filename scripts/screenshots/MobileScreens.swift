import XCTest

@MainActor
final class MobileScreens: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment = XCUIApplication.screenshotEnvironment
    }

    func testPhone() throws {
        try signIn()
        app.tap("Play", in: .button)
        Camera.pause(3)
        try Camera.take("ios-home")
        openContinueListening()
        Camera.pause(4)
        try Camera.take("ios-album")
        app.tap("Marlow Vane", in: .button)
        Camera.pause(4)
        try Camera.take("ios-artist")
        app.tap("Library", in: .button)
        app.tap("Albums")
        app.tap("Midnight Tokens, Coral Arcade")
        Camera.pause(2)
        song("Midnight Tokens").tap()
        Camera.pause(2)
        openPlayer("Midnight Tokens")
        let position = app.find("Playback Position")
        XCTAssertTrue(position.waitForExistence(timeout: 20), app.debugDescription)
        position.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: position.coordinate(withNormalizedOffset: CGVector(dx: 0.42, dy: 0.5)))
        Camera.pause(3)
        try Camera.take("ios-player")
    }

    func testPad() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        try signIn()
        try Camera.take("ipad-home")
        app.tap("Statistics")
        Camera.pause(8)
        try Camera.take("ipad-statistics")
        app.tap("Albums")
        Camera.pause(5)
        try Camera.take("ipad-albums")
    }

    func testDuoOpen() throws {
        try signIn()
        try Camera.take("duo-home")
        app.tap("Library", in: .button)
        app.tap("Statistics")
        Camera.pause(8)
        try Camera.take("duo-statistics")
    }

    func testDuoClosed() throws {
        app.launch()
        waitForLibrary()
        try Camera.take("duo-closed")
    }

    private func signIn() throws {
        app.launch()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 60), app.debugDescription)
        name.tap()
        name.typeText("yl33ly Music\n")
        waitForLibrary()
    }

    private func waitForLibrary() {
        XCTAssertTrue(app.find("Recently Added").waitForExistence(timeout: 90), app.debugDescription)
        XCTAssertTrue(app.find("Golden Static").waitForExistence(timeout: 60), app.debugDescription)
        Camera.pause(12)
    }

    private func openContinueListening() {
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Continue Listening")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20), app.debugDescription)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).tap()
    }

    private func song(_ title: String) -> XCUIElement {
        let rows = app.cells.containing(NSPredicate(format: "label CONTAINS %@", "Coral Arcade"))
            .containing(NSPredicate(format: "label CONTAINS %@", title))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 20), app.debugDescription)
        return rows.firstMatch
    }

    private func openPlayer(_ title: String) {
        let titles = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", title))
            .allElementsBoundByIndex.filter { $0.isHittable }
        titles.max { $0.frame.midY < $1.frame.midY }?.tap()
    }
}
