#if os(iOS)
import OSLog
import SwiftUI
import Tokens
import UIKit
import yl33lyMusicCore

struct AppIconScreen: View {
    @Binding var selection: AppIcon

    var body: some View {
        Form {
            AppIconPicker(selection: $selection)
                .listRowInsets(EdgeInsets(top: Spacing.l, leading: Spacing.l, bottom: Spacing.l, trailing: Spacing.l))
        }
        .navigationTitle("App Icon")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AppIconPicker: View {
    @Binding var selection: AppIcon
    @State private var isChanging = false

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: Self.columnWidth), spacing: Spacing.s, alignment: .top)], spacing: Spacing.l) {
            ForEach(AppIcon.allCases) { icon in
                let isSelected = selection == icon
                Button {
                    choose(icon)
                } label: {
                    VStack(spacing: Spacing.s) {
                        Image("Preview-\(icon.rawValue)")
                            .resizable()
                            .scaledToFit()
                            .frame(width: Self.size, height: Self.size)
                            .padding(Self.ringGap)
                            .overlay {
                                RoundedRectangle(cornerRadius: Self.radius + Self.ringGap, style: .continuous)
                                    .strokeBorder(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: Self.ringWidth)
                            }
                        Text(verbatim: icon.title)
                            .font(.caption)
                            .fontWeight(isSelected ? .semibold : .regular)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: icon.title))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .disabled(isChanging)
        .animation(Motion.quick, value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func choose(_ icon: AppIcon) {
        guard icon != selection, !isChanging else { return }
        selection = icon
        isChanging = true
        Task {
            do {
                try await UIApplication.shared.setAlternateIconName(icon.alternateName)
            } catch {
                Self.log.error("App icon not changed: \(error.localizedDescription)")
                selection = .current
            }
            isChanging = false
        }
    }

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "AppIcon")
    private static let size: CGFloat = 60
    private static let columnWidth: CGFloat = 72
    private static let radius: CGFloat = 14
    private static let ringGap: CGFloat = 4
    private static let ringWidth: CGFloat = 2
}
#endif
