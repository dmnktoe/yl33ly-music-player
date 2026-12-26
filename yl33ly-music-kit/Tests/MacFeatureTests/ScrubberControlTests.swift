#if os(macOS)
import AppKit
import Testing
@testable import MacFeature

@MainActor
@Suite("Scrubber")
struct ScrubberControlTests {
    private func event(_ type: NSEvent.EventType) throws -> NSEvent {
        try #require(NSEvent.mouseEvent(
            with: type, location: NSPoint(x: 100, y: 5), modifierFlags: [], timestamp: 0, windowNumber: 0,
            context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        ))
    }

    private func control() -> ScrubberControl {
        let control = ScrubberControl(frame: NSRect(x: 0, y: 0, width: 200, height: 11))
        control.entryID = 1
        control.duration = 200
        return control
    }

    @Test("Letting go of the knob seeks in the song that is playing")
    func seeks() throws {
        let control = control()
        var seeks = 0
        control.onSeek = { _ in seeks += 1 }
        control.mouseDown(with: try event(.leftMouseDown))
        control.mouseUp(with: try event(.leftMouseUp))
        #expect(seeks == 1)
    }

    @Test("A song that starts while the knob is held isn't moved")
    func songChanges() throws {
        let control = control()
        var seeks = 0
        control.onSeek = { _ in seeks += 1 }
        control.mouseDown(with: try event(.leftMouseDown))
        control.entryID = 2
        control.mouseDragged(with: try event(.leftMouseDragged))
        control.mouseUp(with: try event(.leftMouseUp))
        #expect(seeks == 0)
    }
}
#endif
