#if os(macOS)
import AppKit
import yl33lyMusicCore

public final class AppDelegate: NSObject, NSApplicationDelegate {
    static weak var model: AppModel?

    override public init() {
        super.init()
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    public func applicationWillFinishLaunching(_ notification: Notification) {
        AppAppearance.stored.apply()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        HitchMonitor.startIfRequested()
        SpaceKeyGuard.install()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            let hasMain = NSApp.windows.contains { $0.identifier?.rawValue == "main" }
            if !hasMain { WindowState.shared.openMainWindow?() }
        }
    }

    public func applicationWillTerminate(_ notification: Notification) {
        WindowState.shared.isTerminating = true
    }

    public func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        guard let session = Self.model?.session else { return nil }
        return DockMenu.make(session: session)
    }
}
#endif

