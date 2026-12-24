#if os(macOS)
import AppKit
import SwiftUI
import yl33lyMusicCore

struct PureBlackBackdrop: ViewModifier {
    @AppStorage(SettingsKey.pureBlack, store: AppProfile.defaults) private var pureBlack = false
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background(WindowBackground(color: pureBlack && colorScheme == .dark ? .black : .windowBackgroundColor))
    }
}

private struct WindowBackground: NSViewRepresentable {
    let color: NSColor

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ probe: Probe, context: Context) { probe.color = color }

    final class Probe: NSView {
        var color = NSColor.windowBackgroundColor {
            didSet { window?.backgroundColor = color }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.backgroundColor = color
        }
    }
}
#endif
