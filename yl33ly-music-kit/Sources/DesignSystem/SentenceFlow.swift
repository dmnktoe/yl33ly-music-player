import SwiftUI

struct SentenceFlow: Layout {
    let spacing: CGFloat
    let linePitch: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(width: proposal.width ?? .infinity, subviews: subviews)
        guard let first = rows.first, let last = rows.last else { return .zero }
        return CGSize(
            width: rows.reduce(0) { max($0, width(of: $1)) },
            height: ascent(of: first) + linePitch * CGFloat(rows.count - 1) + descent(of: last)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = rows(width: bounds.width, subviews: subviews)
        guard let first = rows.first else { return }
        var baseline = bounds.minY + ascent(of: first)
        for row in rows {
            var x = bounds.minX
            for run in row {
                for item in run.items {
                    item.subview.place(
                        at: CGPoint(x: x, y: baseline - item.ascent), anchor: .topLeading,
                        proposal: ProposedViewSize(item.size)
                    )
                    x += item.size.width
                }
                x += spacing
            }
            baseline += linePitch
        }
    }

    private struct Item {
        let subview: LayoutSubview
        let size: CGSize
        let ascent: CGFloat
    }

    private struct Run {
        var items: [Item] = []

        var width: CGFloat { items.reduce(0) { $0 + $1.size.width } }
    }

    private func rows(width: CGFloat, subviews: Subviews) -> [[Run]] {
        var runs: [Run] = []
        for subview in subviews {
            if runs.isEmpty || !subview[SentenceAttachment.self] {
                runs.append(Run())
            }
            let dimensions = subview.dimensions(in: ProposedViewSize(width: width, height: nil))
            runs[runs.count - 1].items.append(Item(
                subview: subview,
                size: CGSize(width: dimensions.width, height: dimensions.height),
                ascent: dimensions[.firstTextBaseline]
            ))
        }
        var rows: [[Run]] = []
        var used: CGFloat = 0
        for run in runs {
            if let last = rows.indices.last, used + spacing + run.width <= width + Self.slack {
                rows[last].append(run)
                used += spacing + run.width
            } else {
                rows.append([run])
                used = run.width
            }
        }
        return rows
    }

    private static let slack: CGFloat = 0.5

    private func width(of row: [Run]) -> CGFloat {
        row.reduce(0) { $0 + $1.width } + spacing * CGFloat(max(row.count - 1, 0))
    }

    private func ascent(of row: [Run]) -> CGFloat {
        row.flatMap(\.items).reduce(0) { max($0, $1.ascent) }
    }

    private func descent(of row: [Run]) -> CGFloat {
        row.flatMap(\.items).reduce(0) { max($0, $1.size.height - $1.ascent) }
    }
}

private struct SentenceAttachment: LayoutValueKey {
    static let defaultValue = false
}

extension View {
    func sentenceAttached(_ isAttached: Bool) -> some View {
        layoutValue(key: SentenceAttachment.self, value: isAttached)
    }
}
