#if os(watchOS)
import SwiftUI
import WatchKit

struct CompanionVolume: WKInterfaceObjectRepresentable {
    func makeWKInterfaceObject(context: Context) -> WKInterfaceVolumeControl {
        WKInterfaceVolumeControl(origin: .companion)
    }

    func updateWKInterfaceObject(_ control: WKInterfaceVolumeControl, context: Context) {
        Task { @MainActor in control.focus() }
    }
}
#endif
