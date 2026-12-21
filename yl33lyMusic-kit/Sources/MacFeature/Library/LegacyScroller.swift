#if os(macOS)
import AppKit
import SwiftUI

struct LegacyScroller: NSViewRepresentable {
    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ probe: Probe, context: Context) {}

    final class Probe: NSView {
        private static let holds = NSMapTable<NSScrollView, NSKeyValueObservation>.weakToStrongObjects()

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil, let scrollView = enclosingScrollView,
                  Self.holds.object(forKey: scrollView) == nil else { return }
            scrollView.hasHorizontalScroller = false
            scrollView.hasVerticalScroller = true
            scrollView.autohidesScrollers = false
            scrollView.scrollerStyle = .legacy
            let observation = scrollView.observe(\.scrollerStyle) { scrollView, _ in
                MainActor.assumeIsolated {
                    if scrollView.scrollerStyle != .legacy { scrollView.scrollerStyle = .legacy }
                }
            }
            Self.holds.setObject(observation, forKey: scrollView)
        }
    }
}
struct LibraryScrollView<Content: View>: View {
    var showsPersistentScroller = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    if showsPersistentScroller {
                        LegacyScroller()
                    }
                }
        }
        .scrollIndicators(showsPersistentScroller ? .visible : .automatic, axes: .vertical)
    }
}

struct OverlayScroller: NSViewRepresentable {
    var hidesSelection = false

    func makeNSView(context: Context) -> Probe {
        let probe = Probe()
        probe.hidesSelection = hidesSelection
        return probe
    }

    func updateNSView(_ probe: Probe, context: Context) {
        probe.configure()
    }

    final class Probe: NSView {
        var hidesSelection = false
        private static let styles = NSMapTable<NSScrollView, NSKeyValueObservation>.weakToStrongObjects()

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            configure()
        }

        func configure() {
            guard window != nil, let scrollView = enclosingScrollView else { return }
            if hidesSelection, let table = scrollView.documentView as? NSTableView, table.selectionHighlightStyle != .none {
                table.selectionHighlightStyle = .none
            }
            if scrollView.scrollerStyle != .overlay { scrollView.scrollerStyle = .overlay }
            guard Self.styles.object(forKey: scrollView) == nil else { return }
            let observation = scrollView.observe(\.scrollerStyle) { scrollView, _ in
                MainActor.assumeIsolated {
                    if scrollView.scrollerStyle != .overlay { scrollView.scrollerStyle = .overlay }
                }
            }
            Self.styles.setObject(observation, forKey: scrollView)
        }
    }
}
#endif
