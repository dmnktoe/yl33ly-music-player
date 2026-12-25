#if os(macOS)
import AppKit
#else
import UIKit
#endif

enum AppLifecycle {
    static var suspendNotification: Notification.Name {
        #if os(macOS)
        NSApplication.willTerminateNotification
        #else
        UIApplication.didEnterBackgroundNotification
        #endif
    }

    static var resumeNotification: Notification.Name {
        #if os(macOS)
        NSApplication.didBecomeActiveNotification
        #else
        UIApplication.willEnterForegroundNotification
        #endif
    }
}

