#if os(watchOS)
import WatchKit

enum WatchHaptics {
    static func click() {
        WKInterfaceDevice.current().play(.click)
    }

    static func start() {
        WKInterfaceDevice.current().play(.start)
    }

    static func success() {
        WKInterfaceDevice.current().play(.success)
    }

    static func failure() {
        WKInterfaceDevice.current().play(.failure)
    }
}
#endif
