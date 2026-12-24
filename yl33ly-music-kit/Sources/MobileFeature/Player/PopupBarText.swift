#if os(iOS)
import SwiftUI
import Tokens

struct PopupBarText: View {
    let text: String
    var color: UIColor = .label

    @State private var shown: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            MarqueeText(text: shown ?? text, color: color)
                .id(shown ?? text)
                .transition(.asymmetric(
                    insertion: .offset(y: reduceMotion ? 0 : Self.travel).combined(with: .opacity),
                    removal: .offset(y: reduceMotion ? 0 : -Self.travel).combined(with: .opacity)
                ))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: text, initial: true) { old, new in
            withAnimation(old == new ? nil : Motion.standard) { shown = new }
        }
        .allowsHitTesting(false)
    }

    private static let travel: CGFloat = 6
}
#endif
