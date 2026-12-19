#if os(macOS)
import AppKit
import SwiftUI
import Tokens

struct PlayerToolbarMetrics: Equatable {
    static let buttonWidth: CGFloat = 34
    static let groupInset = Spacing.xs
    static let groupSpacing = Spacing.m
    static let speakerWidth: CGFloat = 14
    static let volumeInset = Spacing.s
    static let separatorWidth = Spacing.xs

    let volumeWidth: CGFloat
    let pageTitleWidth: CGFloat
    let pageTitleOpacity: Double

    init(width: CGFloat) {
        // Spend extra space on the track first. Fade the page title before only initials fit.
        volumeWidth = min(90, max(32, 32 + (width - 620) / 5))
        pageTitleWidth = min(160, max(0, (width - 810) / 2))
        pageTitleOpacity = min(1, max(0, (pageTitleWidth - 68) / 28))
    }
}

@Observable
final class MainWindowLayout {
    private(set) var homeColumns = HomeView.Columns(width: 0)

    private(set) var isLiveResizing = false
    @ObservationIgnored private var detailWidth: CGFloat = 0

    func update(detailWidth: CGFloat) {
        guard detailWidth.isFinite, detailWidth > 0 else { return }
        self.detailWidth = detailWidth
        if !isLiveResizing { updateHomeColumns() }
    }

    func beginLiveResize() {
        isLiveResizing = true
    }

    func endLiveResize() {
        isLiveResizing = false
        updateHomeColumns()
    }

    private func updateHomeColumns() {
        let columns = HomeView.Columns(width: detailWidth)
        if homeColumns != columns { homeColumns = columns }
    }
}

struct WindowResizeProbe: NSViewRepresentable {
    let layout: MainWindowLayout

    func makeNSView(context: Context) -> Probe {
        let view = Probe()
        view.layout = layout
        return view
    }

    func updateNSView(_ view: Probe, context: Context) {
        view.layout = layout
    }

    final class Probe: NSView {
        weak var layout: MainWindowLayout?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewWillStartLiveResize() {
            super.viewWillStartLiveResize()
            layout?.beginLiveResize()
        }

        override func viewDidEndLiveResize() {
            super.viewDidEndLiveResize()
            layout?.endLiveResize()
        }
    }
}

#endif
