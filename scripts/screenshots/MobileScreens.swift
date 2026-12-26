import XCTest

final class MobileScreens: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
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

    @MainActor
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

    @MainActor
    func testDuoOpen() throws {
        try setHinge(to: .pi)
        try signIn()
        try Camera.take("duo-home")
        app.tap("Library", in: .button)
        app.tap("Statistics")
        Camera.pause(8)
        try Camera.take("duo-statistics")
    }

    @MainActor
    func testDuoClosed() throws {
        try setHinge(to: 0)
        launch()
        waitForLibrary()
        try Camera.take("duo-closed")
    }
}

@MainActor
private extension MobileScreens {
    var app: XCUIApplication { XCUIApplication() }

    func setHinge(to angle: CGFloat) throws {
        try XCTUnwrap(XCUIDevice.shared.hinge).angle = angle
        Camera.pause(3)
    }

    func launch() {
        let target = XCUIApplication()
        target.launchEnvironment = XCUIApplication.screenshotEnvironment
        target.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        target.launch()
    }

    func signIn() throws {
        launch()
        let name = app.textFields.matching(NSPredicate(format: "placeholderValue == %@", "Name (optional)")).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 60), app.debugDescription)
        name.tap()
        name.typeText("yl33ly Music\n")
        waitForLibrary()
    }

    func waitForLibrary() {
        XCTAssertTrue(app.find("Recently Added").waitForExistence(timeout: 90), app.debugDescription)
        let player = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Golden Static")).firstMatch
        XCTAssertTrue(player.waitForExistence(timeout: 60), app.debugDescription)
        Camera.pause(12)
    }

    func openContinueListening() {
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Continue Listening")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20), app.debugDescription)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).tap()
    }

    func song(_ title: String) -> XCUIElement {
        let rows = app.cells.containing(NSPredicate(format: "label CONTAINS %@", "Coral Arcade"))
            .containing(NSPredicate(format: "label CONTAINS %@", title))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 20), app.debugDescription)
        return rows.firstMatch
    }

    func openPlayer(_ title: String) {
        let titles = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", title))
            .allElementsBoundByIndex.filter { $0.isHittable }
        titles.max { $0.frame.midY < $1.frame.midY }?.tap()
    }
}
