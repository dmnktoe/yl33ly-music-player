import SwiftUI
import Tokens

public struct TintBand: ViewModifier {
    let tint: Color

    @Environment(\.colorScheme) private var colorScheme

    public init(tint: Color) {
        self.tint = tint
    }

    public func body(content: Content) -> some View {
        content
            .foregroundStyle(text, text.opacity(Emphasis.secondaryOnArtwork))
            .background {
                TintGradient(tint)
                    .overlay(base.opacity(Self.shade))
                    .accessibilityHidden(true)
            }
            .clipped()
            .contentShape(.rect)
    }

    private var isLight: Bool { colorScheme == .light }
    private var text: Color { isLight ? .black : .white }
    private var base: Color { isLight ? .white : .black }

    private static let shade = 0.06
}
