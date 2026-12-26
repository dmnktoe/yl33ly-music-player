#if os(watchOS)
import SwiftUI

private struct SymbolReplacement: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
    }
}

private struct SymbolBounce: ViewModifier {
    let value: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.symbolEffect(.bounce, value: reduceMotion ? false : value)
    }
}

extension View {
    func symbolReplacement() -> some View {
        modifier(SymbolReplacement())
    }

    func symbolBounce(value: Bool) -> some View {
        modifier(SymbolBounce(value: value))
    }
}
#endif
