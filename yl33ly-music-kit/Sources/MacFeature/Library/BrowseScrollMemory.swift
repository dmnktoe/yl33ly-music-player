#if os(macOS)
import AppKit
import SwiftUI

final class BrowseScrollMemory {
    var anchor: String?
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
        coordinateSpace(.named(GridRowMeasure.space))
            .background {
                BrowseScrollAnchor(
                    memory: memory, layout: layout, count: ids.count,
                    id: { ids.indices.contains($0) ? ids[$0] : nil },
                    index: { ids.firstIndex(of: $0) }
                )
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
    }

    let memory: BrowseScrollMemory
    let layout: Layout
    let count: Int
    let id: (Int) -> String?
    let index: (String) -> Int?

    func makeNSView(context: Context) -> Probe { Probe(memory: memory) }

    func updateNSView(_ probe: Probe, context: Context) {
        probe.adopt(self)
    }

    final class Probe: NSView {
        private var source: BrowseScrollAnchor?
        private let memory: BrowseScrollMemory
        private var pending: String?
        private var lastTarget: CGFloat?
        private var steadyCount = 0
        private var restoredOrigin: CGFloat?
        private var attempts = 0
        private var isWaiting = false
        private weak var table: NSTableView?
        private weak var clip: NSClipView?

        init(memory: BrowseScrollMemory) {
            self.memory = memory
            pending = memory.anchor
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
                lastTarget = nil
                steadyCount = 0
                attempts = 0
            }
            attach()
        }

        private func attach() {
            guard window != nil, let source else { return }
            if clip == nil { find(for: source.layout) }
            settle()
            guard clip == nil || pending != nil, !isWaiting else { return }
            guard attempts < Self.attemptLimit else {
                pending = nil
                return
            }
            attempts += 1
            isWaiting = true
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.retryDelay) { [weak self] in
                self?.isWaiting = false
                self?.attach()
            }
        }

        private func find(for layout: Layout) {
            let found: NSClipView?
            if case .table = layout {
                table = coveredTable()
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

        private func coveredTable() -> NSTableView? {
            let own = convert(bounds, to: nil)
            var ancestor = superview
            while let view = ancestor {
                if let table = Self.tables(in: view).first(where: { table in
                    guard let scroll = table.enclosingScrollView else { return false }
                    let overlap = scroll.convert(scroll.bounds, to: nil).intersection(own)
                    return overlap.width * overlap.height > own.width * own.height * Self.coverShare
                }) { return table }
                ancestor = view.superview
            }
            return nil
        }

        private static func tables(in view: NSView) -> [NSTableView] {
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

        private func position(of index: Int, in clip: NSClipView, source: BrowseScrollAnchor) -> CGFloat? {
            if case .table(let leadingRows) = source.layout {
                guard let table, table.numberOfRows >= source.count + leadingRows else { return nil }
                return clip.convert(table.rect(ofRow: index + leadingRows), from: table).minY
            }
            guard let rows = rows(in: clip, source: source) else { return nil }
            return rows.knownTop + CGFloat(index / rows.columns - rows.knownRow) * rows.pitch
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
            guard let wanted = pending, let source, let clip, source.count > 0, clip.bounds.height > 0 else { return }
            guard let index = source.index(wanted) else {
                pending = nil
                return
            }
            guard let position = position(of: index, in: clip, source: source) else { return }
            let wantedOrigin = NSPoint(x: clip.bounds.minX, y: position - clip.contentInsets.top)
            let origin = clip.constrainBoundsRect(NSRect(origin: wantedOrigin, size: clip.bounds.size)).origin
            let isSteady = lastTarget.map { abs($0 - origin.y) < Self.topSlack } ?? false
            let isReached = abs(origin.y - wantedOrigin.y) < Self.topSlack
            steadyCount = isSteady ? steadyCount + 1 : 0
            lastTarget = origin.y
            clip.scroll(to: origin)
            clip.enclosingScrollView?.reflectScrolledClipView(clip)
            if steadyCount >= (isReached ? 1 : Self.shortContentPatience) {
                pending = nil
                restoredOrigin = origin.y
            }
        }

        @objc private func scrolled() {
            guard pending == nil, window != nil, let source, let clip else { return }
            if let restoredOrigin, abs(clip.bounds.minY - restoredOrigin) < Self.topSlack { return }
            restoredOrigin = nil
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
        private static let attemptLimit = 20
        private static let shortContentPatience = 6
        private static let retryDelay = 0.05
    }
}
#endif
