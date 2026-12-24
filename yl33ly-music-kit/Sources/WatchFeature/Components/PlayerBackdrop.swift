#if os(watchOS)
import NowPlayingShare
import SwiftUI
import Tokens

extension Color {
    init(_ tint: WidgetTint) {
        self.init(red: tint.red, green: tint.green, blue: tint.blue)
    }
}

extension WidgetTint {
    var glow: Color { Color(legible.brightened(by: Self.gradientLift)) }
    var shade: Color { Color(legible.brightened(by: Self.gradientDrop)) }
}

struct PlayerBackdrop: View {
    let artwork: WatchModel.Artwork?

    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        ZStack {
            Color.black
            if !isLuminanceReduced {
                if let artwork {
                    Image(uiImage: artwork.image)
                        .resizable()
                        .scaledToFill()
                        .blur(radius: Self.blur, opaque: true)
                        .opacity(Self.artworkOpacity)
                        .id(artwork.id)
                        .transition(.opacity)
                }
                LinearGradient(
                    colors: [tint.glow.opacity(Self.glowOpacity), tint.shade.opacity(Self.shadeOpacity), .black],
                    startPoint: .top, endPoint: .bottom
                )
            }
        }
        .animation(Motion.standard, value: artwork?.id)
        .animation(Motion.standard, value: isLuminanceReduced)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var tint: WidgetTint { artwork?.tint ?? .brand }

    private static let blur: CGFloat = 28
    private static let artworkOpacity = 0.6
    private static let glowOpacity = 0.55
    private static let shadeOpacity = 0.5
}

struct TintedRowBackground: View {
    let tint: WidgetTint?

    var body: some View {
        RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [(tint ?? .brand).glow, (tint ?? .brand).shade], startPoint: .topLeading, endPoint: .bottomTrailing
                )
            )
    }

    private static let radius: CGFloat = 18
}
#endif
