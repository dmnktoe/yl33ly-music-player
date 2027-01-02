import XCTest

@MainActor
enum Camera {
    static func take(_ name: String) throws {
        let folder = try XCTUnwrap(ProcessInfo.processInfo.environment["SCREENSHOTS"])
        let request = URL(filePath: folder).appending(path: "\(name).request")
        let done = URL(filePath: folder).appending(path: "\(name).done")
        try Data().write(to: request)
        let deadline = ProcessInfo.processInfo.systemUptime + 180
        while !FileManager.default.fileExists(atPath: done.path()) {
            guard ProcessInfo.processInfo.systemUptime < deadline else { throw CameraError.noPicture(name) }
            pause(0.5)
        }
    }

    static func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: .now.addingTimeInterval(seconds))
    }
}

enum CameraError: Error {
    case noPicture(String)
}

@MainActor
extension XCUIApplication {
    static let screenshotEnvironment = [
        "HTTPWAV_PROFILE": "screenshots",
        "NAVIDROME_TEST_URL": "http://localhost:4533",
        "NAVIDROME_TEST_USER": "demo",
        "NAVIDROME_TEST_PASSWORD": "demo",
    ]

    func find(_ label: String, in type: XCUIElement.ElementType = .any) -> XCUIElement {
        descendants(matching: type).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    func tap(_ label: String, in type: XCUIElement.ElementType = .any) {
        let element = find(label, in: type)
        XCTAssertTrue(element.waitForExistence(timeout: 30), "\(label) is missing\n\(debugDescription)")
        if element.isHittable {
            element.tap()
        } else {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
    }
}
