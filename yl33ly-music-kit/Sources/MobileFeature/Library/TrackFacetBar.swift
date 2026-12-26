#if os(iOS)
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TrackFacetBar: View {
    @Bindable var filter: TrackFacetFilter

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.s) {
                ForEach(filter.facets.all, id: \.self) { facet in
                    chip(facet)
                }
            }
            .padding(.vertical, Spacing.xs)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, SmartListHeroMetrics.margin, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: filter.selection)
    }

    private func chip(_ facet: TrackFacet) -> some View {
        let isSelected = filter.selection == facet
        return Button {
            withAnimation(Motion.standard) { filter.selection = isSelected ? nil : facet }
        } label: {
            HStack(spacing: Spacing.xs) {
                if isSelected {
                    Image(systemName: "xmark")
                        .imageScale(.small)
                } else if case .mood(let mood) = facet {
                    Image(systemName: mood.systemImage)
                        .imageScale(.small)
                }
                Text(verbatim: facet.title)
            }
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .foregroundStyle(isSelected ? Palette.onAccent : Color.primary)
            .padding(.horizontal, Spacing.l)
            .frame(minHeight: Self.height)
            .background(isSelected ? Color.primary : Color.primary.opacity(Self.fill), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(verbatim: facet.title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private static let height: CGFloat = 36
    private static let fill = 0.1
}
#endif
