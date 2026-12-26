#if os(macOS)
import Testing
@testable import MacFeature

@Suite("Dock menu")
struct DockControlsTests {
    @Test("While a station is on, the menu follows the radio and not the paused library", arguments: [true, false])
    func radio(canSwitchStations: Bool) {
        let controls = DockControls.make(
            isRadio: true, isRadioPlaying: true, canSwitchStations: canSwitchStations, isLibraryPlaying: false, hasTrack: true
        )
        #expect(controls == DockControls(isRadio: true, isPlaying: true, canSkip: canSwitchStations))
    }

    @Test("Without a station the menu follows the library", arguments: [true, false])
    func library(hasTrack: Bool) {
        let controls = DockControls.make(
            isRadio: false, isRadioPlaying: false, canSwitchStations: true, isLibraryPlaying: hasTrack, hasTrack: hasTrack
        )
        #expect(controls == DockControls(isRadio: false, isPlaying: hasTrack, canSkip: hasTrack))
    }
}
#endif
