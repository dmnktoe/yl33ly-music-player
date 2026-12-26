#if os(iOS)
import SwiftUI
import Tokens

struct DetailHeadline<Details: View>: View {
    let title: String
    @ViewBuilder let details: Details

    var body: some View {
        VStack(spacing: Spacing.xs) {
            Text(title)
                .font(.title2.weight(.semibold))
                .tracking(Self.titleTracking)
                .accessibilityAddTraits(.isHeader)
            details
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
    }

    private static var titleTracking: CGFloat { -0.4 }
}
#endif
