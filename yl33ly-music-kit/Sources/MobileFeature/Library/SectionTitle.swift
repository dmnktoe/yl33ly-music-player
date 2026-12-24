#if os(iOS)
import SwiftUI
import Tokens

struct SectionTitle: View {
    let title: LocalizedStringKey

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
            Text(title)
                .tracking(-0.4)
                .accessibilityAddTraits(.isHeader)
            Image(systemName: "chevron.forward")
                .imageScale(.small)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .font(.title2.weight(.semibold))
    }
}
#endif
