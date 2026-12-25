import Tokens
import SwiftUI

public struct PlayShuffleButtons: View {
    public enum Emphasis: Sendable {
        case accent
        case neutral
        case tinted(Color)
        case tintedBackdrop(Color)
        case onArtwork
    }

    @Environment(\.self) private var environment
    let emphasis: Emphasis
    let isPlaying: Bool
    let play: () -> Void
    let shuffle: () -> Void

    public init(emphasis: Emphasis = .accent, isPlaying: Bool = false, play: @escaping () -> Void, shuffle: @escaping () -> Void) {
        self.emphasis = emphasis
        self.isPlaying = isPlaying
        self.play = play
        self.shuffle = shuffle
    }

    public var body: some View {
        let buttons = HStack(spacing: Spacing.m) {
            playButton
                #if os(macOS)
                .modifier(HeaderButtonPointer())
                .help(isPlaying ? String(localized: "Pause", bundle: .module) : String(localized: "Play", bundle: .module))
                #endif
            shuffleButton
                #if os(macOS)
                .modifier(HeaderButtonPointer())
                .help(String(localized: "Shuffle", bundle: .module))
                #endif
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .controlSize(.large)
        .fontWeight(.semibold)
        switch emphasis {
        case .accent:
            buttons
        case .neutral:
            buttons.tint(Color.primary)
        case .tinted, .tintedBackdrop, .onArtwork:
            buttons
        }
    }

    @ViewBuilder
    private var shuffleButton: some View {
        let label = Label(String(localized: "Shuffle", bundle: .module), systemImage: "shuffle")
            .labelStyle(.titleAndIcon)
            .frame(maxWidth: .infinity)
        switch emphasis {
        case .tinted(let color):
            Button(action: shuffle) { label.foregroundStyle(color) }
                .buttonStyle(.glass)
                .tint(nil)
        case .tintedBackdrop:
            Button(action: shuffle) { label.foregroundStyle(Color.primary) }
                .buttonStyle(.glass)
                .tint(nil)
        case .accent, .neutral:
            Button(action: shuffle) { label }
                .buttonStyle(.glass)
        case .onArtwork:
            Button(action: shuffle) { label }
                .buttonStyle(ArtworkButtonStyle(fill: .white.opacity(Self.artworkFill), foreground: .white))
        }
    }

    @ViewBuilder
    private var playButton: some View {
        let label = PlayPauseLabel(isPlaying: isPlaying)
            .labelStyle(.titleAndIcon)
            .frame(maxWidth: .infinity)
        switch emphasis {
        case .accent:
            Button(action: play) { label.foregroundStyle(Palette.onAccent) }
                .buttonStyle(.glassProminent)
                .tint(Palette.accent)
        case .tinted(let color), .tintedBackdrop(let color):
            #if os(macOS)
            Button(action: play) { label.foregroundStyle(Color.white) }
                .buttonStyle(.glassProminent)
                .tint(playBackground(for: color))
            #else
            Button(action: play) { label.foregroundStyle(labelColor(on: color)) }
                .buttonStyle(.glassProminent)
                .tint(color)
            #endif
        case .neutral:
            Button(action: play) { label }
                .buttonStyle(.glass)
        case .onArtwork:
            Button(action: play) { label }
                .buttonStyle(ArtworkButtonStyle(fill: .white, foreground: .black))
        }
    }

    private static let artworkFill = 0.22

    #if os(macOS)
    private func playBackground(for tint: Color) -> Color {
        let color = tint.resolve(in: environment)
        let red = Double(min(max(color.linearRed, 0), 1))
        let green = Double(min(max(color.linearGreen, 0), 1))
        let blue = Double(min(max(color.linearBlue, 0), 1))
        let luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        let luminanceLimit = 1.05 / 4.5 - 0.05
        guard luminance > luminanceLimit else { return tint }
        let scale = luminanceLimit / luminance
        return Color(.sRGBLinear, red: red * scale, green: green * scale, blue: blue * scale)
    }
    #else
    private func labelColor(on tint: Color) -> Color {
        let resolved = tint.resolve(in: environment)
        let luminance = 0.2126 * resolved.linearRed + 0.7152 * resolved.linearGreen + 0.0722 * resolved.linearBlue
        let contrastWithWhite = 1.05 / (luminance + 0.05)
        return contrastWithWhite < Self.minimumWhiteContrast ? .black : .white
    }

    private static let minimumWhiteContrast: Float = 3
    #endif
}

private struct ArtworkButtonStyle: ButtonStyle {
    let fill: Color
    let foreground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .padding(.horizontal, Spacing.l)
            .frame(minHeight: Self.height)
            .background(fill, in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }

    private static let height: CGFloat = 50
    private static let pressedOpacity = 0.7
}

#if os(macOS)
private struct HeaderButtonPointer: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content.pointerStyle(isEnabled ? .link : .default)
    }
}
#endif
