#if os(macOS)
import AppKit
import SwiftUI
import Tokens

final class BrowseScrollMemory {
    var anchor: String?
    var selection = Set<String>() {
        didSet { opensOnSelection = !selection.isEmpty }
    }
    var opensOnSelection = false
    let tracks = TrackScrollMemory()

    func start(in ids: [String], layout: BrowseScrollAnchor.Layout) -> String? {
        if case .table = layout { return anchor }
        return opensOnSelection ? ids.first(where: selection.contains) ?? anchor : anchor
    }
}

final class GridRowMeasure {
    var frames: [String: CGRect] = [:]
    var size = CGSize.zero

    nonisolated static let space = "browseGrid"
}

extension View {
    func measuresGridRow(_ measure: GridRowMeasure, id: String) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GridRowMeasure.space)) } action: { frame in
            measure.frames[id] = frame
            measure.size = frame.size
        }
        .onDisappear { measure.frames[id] = nil }
    }

    func remembersFirstItem(
        in memory: BrowseScrollMemory, layout: BrowseScrollAnchor.Layout, ids: [String]
    ) -> some View {
        modifier(FirstItemMemory(memory: memory, layout: layout, ids: ids))
    }
}

private struct FirstItemMemory: ViewModifier {
    let memory: BrowseScrollMemory
    let layout: BrowseScrollAnchor.Layout
    let ids: [String]

    @State private var isRestoring: Bool

    init(memory: BrowseScrollMemory, layout: BrowseScrollAnchor.Layout, ids: [String]) {
        self.memory = memory
        self.layout = layout
        self.ids = ids
        _isRestoring = State(initialValue: memory.start(in: ids, layout: layout) != nil)
    }

    func body(content: Content) -> some View {
        content
            .coordinateSpace(.named(GridRowMeasure.space))
            .background {
                BrowseScrollAnchor(
                    memory: memory, start: memory.start(in: ids, layout: layout), layout: layout, count: ids.count,
                    id: { ids.indices.contains($0) ? ids[$0] : nil },
                    index: { ids.firstIndex(of: $0) },
                    onRestored: { isRestoring = false }
                )
            }
            .opacity(isRestoring ? 0 : 1)
            .task {
                try? await Task.sleep(for: BrowseScrollAnchor.restoreLimit)
                isRestoring = false
            }
    }
}

struct BrowseScrollAnchor: NSViewRepresentable {
    enum Layout {
        case table(leadingRows: Int)
        case grid(columns: Int, spacing: CGFloat, row: GridRowMeasure)
        case adaptiveGrid(minimum: CGFloat, spacing: CGFloat, row: GridRowMeasure)

        var columns: Int? {
            if case .grid(let columns, _, _) = self { return columns }
            return nil
        }

        var topMargin: CGFloat {
            if case .table = self { return 0 }
            return Spacing.s
        }
    }

    let memory: BrowseScrollMemory
    let start: String?
    let layout: Layout
    let count: Int
    let id: (Int) -> String?
    let index: (String) -> Int?
    let onRestored: () -> Void

    static let restoreLimit: Duration = .milliseconds(1500)

    func makeNSView(context: Context) -> Probe { Probe(memory: memory, start: start) }

    func updateNSView(_ probe: Probe, context: Context) {
        probe.adopt(self)
    }

    final class Probe: NSView {
        private var source: BrowseScrollAnchor?
        private let memory: BrowseScrollMemory
        private var pending: String?
        private var heldTarget: CGFloat?
        private var heldRounds = 0
        private var restoredOrigin: CGFloat?
        private var rounds = 0
        private var isWaiting = false
        private var isRevealed = false
        private weak var table: NSTableView?
        private weak var clip: NSClipView?

        init(memory: BrowseScrollMemory, start: String?) {
            self.memory = memory
            pending = start
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            attach()
        }

        func adopt(_ anchor: BrowseScrollAnchor) {
            let hasReflowed = source.map { $0.layout.columns != anchor.layout.columns } ?? false
            source = anchor
            if hasReflowed, pending == nil, let kept = memory.anchor {
                pending = kept
                heldTarget = nil
                heldRounds = 0
                rounds = 0
            }
            attach()
        }

        private func attach() {
            guard window != nil, source != nil, !isWaiting, clip == nil || pending != nil else { return }
            guard rounds < Self.roundLimit else {
                finish()
                return
            }
            rounds += 1
            isWaiting = true
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.roundDelay) { [weak self] in
                self?.isWaiting = false
                self?.round()
            }
        }

        private func round() {
            guard window != nil, let source else { return }
            if let clip, !follows(clip, for: source) { release(clip) }
            if clip == nil { find(for: source) }
            settle()
            attach()
        }

        private func finish() {
            pending = nil
            reveal()
        }

        private func reveal() {
            guard !isRevealed else { return }
            isRevealed = true
            source?.onRestored()
        }

        private func find(for source: BrowseScrollAnchor) {
            let found: NSClipView?
            if case .table(let leadingRows) = source.layout {
                table = coveredTable(rowCount: source.count + leadingRows)
                found = table?.enclosingScrollView?.contentView
            } else {
                found = enclosingScrollView?.contentView
            }
            guard let found else { return }
            clip = found
            found.postsBoundsChangedNotifications = true
            NotificationCenter.default.addObserver(
                self, selector: #selector(scrolled), name: NSView.boundsDidChangeNotification, object: found
            )
        }

        private func release(_ clip: NSClipView) {
            NotificationCenter.default.removeObserver(self, name: NSView.boundsDidChangeNotification, object: clip)
            self.clip = nil
            table = nil
        }

        private func follows(_ clip: NSClipView, for source: BrowseScrollAnchor) -> Bool {
            guard case .table(let leadingRows) = source.layout else {
                return clip.documentView != nil && enclosingScrollView?.contentView === clip
            }
            guard let table, clip.documentView === table else { return false }
            return table.numberOfRows == source.count + leadingRows
        }

        private func coveredTable(rowCount: Int) -> NSTableView? {
            let own = convert(bounds, to: nil)
            var ancestor = superview
            while let view = ancestor {
                if let table = Self.tables(in: view).last(where: { table in
                    guard table.numberOfRows == rowCount, let scroll = table.enclosingScrollView else { return false }
                    let overlap = scroll.convert(scroll.bounds, to: nil).intersection(own)
                    return overlap.width * overlap.height > own.width * own.height * Self.coverShare
                }) { return table }
                ancestor = view.superview
            }
            return nil
        }

        private static func tables(in view: NSView) -> [NSTableView] {
            if view is TrackTableView { return [] }
            if let table = view as? NSTableView { return [table] }
            return view.subviews.flatMap(tables)
        }

        private struct Rows {
            let knownRow: Int
            let knownTop: CGFloat
            let pitch: CGFloat
            let columns: Int
            let count: Int
        }

        private func rows(in clip: NSClipView, source: BrowseScrollAnchor) -> Rows? {
            let columns: Int
            let spacing: CGFloat
            let measure: GridRowMeasure
            switch source.layout {
            case .table: return nil
            case .grid(let count, let gap, let row):
                columns = count
                spacing = gap
                measure = row
            case .adaptiveGrid(let minimum, let gap, let row):
                columns = max(1, Int((bounds.width + gap) / (minimum + gap)))
                spacing = gap
                measure = row
            }
            let top = clip.convert(bounds, from: self).minY
            let visibleTop = clip.bounds.minY - top
            let current = measure.frames.filter {
                abs($0.value.width - measure.size.width) < Self.topSlack && abs($0.value.height - measure.size.height) < Self.topSlack
            }
            guard columns > 0, source.count > 0,
                  let nearest = current.min(by: { abs($0.value.minY - visibleTop) < abs($1.value.minY - visibleTop) }),
                  nearest.value.height > 0, let index = source.index(nearest.key) else { return nil }
            return Rows(
                knownRow: index / columns, knownTop: top + nearest.value.minY, pitch: nearest.value.height + spacing,
                columns: columns, count: (source.count + columns - 1) / columns
            )
        }

        private struct Place {
            let top: CGFloat
            let isMeasured: Bool
        }

        private func place(of index: Int, in clip: NSClipView, source: BrowseScrollAnchor) -> Place? {
            if case .table(let leadingRows) = source.layout {
                guard let table else { return nil }
                return Place(top: clip.convert(table.rect(ofRow: index + leadingRows), from: table).minY, isMeasured: true)
            }
            guard let rows = rows(in: clip, source: source) else { return nil }
            let top = rows.knownTop + CGFloat(index / rows.columns - rows.knownRow) * rows.pitch
            return Place(top: top, isMeasured: abs(top - rows.knownTop) <= max(clip.bounds.height, rows.pitch))
        }

        private func index(at top: CGFloat, in clip: NSClipView, source: BrowseScrollAnchor) -> Int? {
            if case .table(let leadingRows) = source.layout {
                guard let table else { return nil }
                let point = clip.convert(NSPoint(x: clip.bounds.midX, y: top + Self.topSlack), to: table)
                let row = table.row(at: NSPoint(x: table.bounds.midX, y: point.y))
                return row >= leadingRows ? row - leadingRows : nil
            }
            guard let rows = rows(in: clip, source: source) else { return nil }
            let row = rows.knownRow + Int(((top - rows.knownTop) / rows.pitch).rounded())
            return min(max(row, 0), rows.count - 1) * rows.columns
        }

        private func settle() {
            guard let wanted = pending, let source, let clip else { return }
            guard source.count > 0 else {
                reveal()
                return
            }
            guard clip.bounds.height > 0 else { return }
            guard let index = source.index(wanted) else {
                finish()
                return
            }
            guard let place = place(of: index, in: clip, source: source) else { return }
            let wantedOrigin = NSPoint(x: clip.bounds.minX, y: place.top - clip.contentInsets.top - source.layout.topMargin)
            let origin = clip.constrainBoundsRect(NSRect(origin: wantedOrigin, size: clip.bounds.size)).origin
            let isHeld = heldTarget.map { abs($0 - origin.y) < Self.topSlack } ?? false
            heldRounds = isHeld ? heldRounds + 1 : 0
            heldTarget = origin.y
            let isThere = abs(clip.bounds.minY - origin.y) < Self.topSlack
            guard isThere || (place.isMeasured && heldRounds >= Self.offsetPatience) else {
                clip.scroll(to: origin)
                clip.enclosingScrollView?.reflectScrolledClipView(clip)
                return
            }
            guard place.isMeasured else { return }
            reveal()
            let isReached = abs(origin.y - wantedOrigin.y) < Self.topSlack
            if isReached || heldRounds >= Self.shortContentPatience {
                pending = nil
                restoredOrigin = clip.bounds.minY
            }
        }

        @objc private func scrolled() {
            guard pending == nil, window != nil, let source, let clip, follows(clip, for: source) else { return }
            if let restoredOrigin, abs(clip.bounds.minY - restoredOrigin) < Self.topSlack { return }
            restoredOrigin = nil
            if case .table = source.layout {} else { memory.opensOnSelection = false }
            let top = clip.bounds.minY + clip.contentInsets.top
            guard top > Self.topSlack else {
                memory.anchor = nil
                return
            }
            guard let index = index(at: top, in: clip, source: source), let id = source.id(index) else { return }
            memory.anchor = id
        }

        private static let topSlack: CGFloat = 1
        private static let coverShare: CGFloat = 0.5
        private static let roundLimit = 120
        private static let offsetPatience = 3
        private static let shortContentPatience = 30
        private static let roundDelay = 0.008
    }
}
#endif
