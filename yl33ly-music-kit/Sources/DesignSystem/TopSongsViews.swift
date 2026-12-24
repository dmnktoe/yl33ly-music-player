import SwiftUI
import Tokens

public struct PlayCountBadge: View {
    let count: Int

    public init(count: Int) {
        self.count = count
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "play.fill")
                .imageScale(.small)
            Text(verbatim: count.formatted())
        }
        .font(.caption.weight(.semibold))
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .background(.fill.tertiary, in: .capsule)
    }
}
