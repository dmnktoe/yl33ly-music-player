import SwiftUI
import Tokens

public struct SpeakerSymbol: View {
    let isPlaying: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(isPlaying: Bool) {
        self.isPlaying = isPlaying
    }

    public var body: some View {
        Image(systemName: isPlaying ? "speaker.wave.2.fill" : "speaker.fill")
            .symbolReplacement()
            .symbolEffect(.variableColor.iterative, isActive: isPlaying && !reduceMotion)
    }
}

public struct FavoriteSymbol: View {
    let isStarred: Bool

    public init(isStarred: Bool) {
        self.isStarred = isStarred
    }

    public var body: some View {
        Image(systemName: isStarred ? "heart.fill" : "heart")
            .symbolReplacement()
            .symbolBounce(when: isStarred)
    }
}

private struct SymbolReplacement: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
    }
}

private struct SymbolBounce: ViewModifier {
    let isOn: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bounces = 0

    func body(content: Content) -> some View {
        content
            .symbolEffect(.bounce.up, value: bounces)
            .onChange(of: isOn) { _, isOn in
                if isOn, !reduceMotion { bounces += 1 }
            }
    }
}

private struct SymbolDrawing: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDrawn = false

    func body(content: Content) -> some View {
        content
            .symbolRenderingMode(.hierarchical)
            .symbolEffect(.drawOn, isActive: !isDrawn && !reduceMotion)
            .onAppear { isDrawn = true }
    }
}

extension View {
    public func symbolReplacement() -> some View {
        modifier(SymbolReplacement())
    }

    public func symbolBounce(when isOn: Bool) -> some View {
        modifier(SymbolBounce(isOn: isOn))
    }

    public func symbolDrawing() -> some View {
        modifier(SymbolDrawing())
    }
}
