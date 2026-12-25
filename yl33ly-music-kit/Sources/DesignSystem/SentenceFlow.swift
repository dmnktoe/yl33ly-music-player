import SwiftUI

struct SentenceFlow: Layout {
    let spacing: CGFloat
    let lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(width: proposal.width ?? .infinity, subviews: subviews)
        let leading = lineSpacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(
            width: rows.reduce(0) { max($0, width(of: $1)) },
            height: rows.reduce(0) { $0 + height(of: $1) } + leading
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(width: bounds.width, subviews: subviews) {
            let rowHeight = height(of: row)
            var x = bounds.minX
            for run in row {
                for item in run.items {
                    item.subview.place(
                        at: CGPoint(x: x, y: y + rowHeight / 2), anchor: .leading,
                        proposal: ProposedViewSize(item.size)
                    )
                    x += item.size.width
                }
                x += spacing
            }
            y += rowHeight + lineSpacing
        }
    }

    private struct Item {
        let subview: LayoutSubview
        let size: CGSize
    }

    private struct Run {
        var items: [Item] = []
        var isKeptTogether = false

        var width: CGFloat { items.reduce(0) { $0 + $1.size.width } }
        var height: CGFloat { items.reduce(0) { max($0, $1.size.height) } }
    }

    private func rows(width: CGFloat, subviews: Subviews) -> [[Run]] {
        var runs: [Run] = []
        for subview in subviews {
            if runs.isEmpty || !subview[SentenceAttachment.self] {
                runs.append(Run(isKeptTogether: subview[SentenceGrouping.self]))
            }
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            runs[runs.count - 1].items.append(Item(subview: subview, size: size))
        }
        var rows: [[Run]] = []
        var used: CGFloat = 0
        for (index, run) in runs.enumerated() {
            let startsGroup = run.isKeptTogether && (index == 0 || !runs[index - 1].isKeptTogether)
            let group = startsGroup ? self.width(of: Array(runs[index...].prefix(while: \.isKeptTogether))) : run.width
            let needed = max(run.width, min(group, width * Self.groupShare))
            if let last = rows.indices.last, used + spacing + needed <= width + Self.slack {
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
    private static let groupShare: CGFloat = 0.5

    private func width(of row: [Run]) -> CGFloat {
        row.reduce(0) { $0 + $1.width } + spacing * CGFloat(max(row.count - 1, 0))
    }

    private func height(of row: [Run]) -> CGFloat {
        row.reduce(0) { max($0, $1.height) }
    }
}

private struct SentenceAttachment: LayoutValueKey {
    static let defaultValue = false
}

private struct SentenceGrouping: LayoutValueKey {
    static let defaultValue = false
}

extension View {
    func sentenceKeptTogether() -> some View {
        layoutValue(key: SentenceGrouping.self, value: true)
    }

    func sentenceAttached(_ isAttached: Bool) -> some View {
        layoutValue(key: SentenceAttachment.self, value: isAttached)
    }
}
