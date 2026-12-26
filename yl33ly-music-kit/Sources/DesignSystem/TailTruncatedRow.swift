import SwiftUI

public struct TailTruncatedRow: Layout {
    public init() {}

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let width = sizes.reduce(0) { $0 + $1.width }
        return CGSize(width: min(width, proposal.width ?? width), height: sizes.map(\.height).max() ?? 0)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified).width }
        var x = bounds.minX
        for (subview, width) in zip(subviews, Self.widths(ideals: ideals, available: bounds.width, minimum: bounds.height * Self.minimumAspect)) {
            subview.place(
                at: CGPoint(x: x, y: bounds.midY), anchor: .leading,
                proposal: ProposedViewSize(width: width, height: bounds.height)
            )
            x += width
        }
    }

    static func widths(ideals: [CGFloat], available: CGFloat, minimum: CGFloat) -> [CGFloat] {
        var widths = ideals
        var remaining = available
        for index in ideals.indices {
            if ideals[index] <= remaining + roundingSlack {
                remaining = max(remaining - ideals[index], 0)
                continue
            }
            for later in ideals.indices where later > index { widths[later] = 0 }
            var cut = index
            var room = remaining
            while cut > 0, room < minimum {
                widths[cut] = 0
                cut -= 1
                room = min(room + ideals[cut], ideals[cut] - 1)
            }
            widths[cut] = max(room, 0)
            break
        }
        return widths
    }

    private static let minimumAspect: CGFloat = 1.5
    private static let roundingSlack: CGFloat = 0.5
}
