#if os(macOS)
import SwiftUI
import Tokens

struct ToolbarAmbience: View {
    let treatment: CoverTreatment

    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            if treatment.palette.isColorful, !reduceTransparency, contrast == .standard {
                let colors = treatment.palette.colors
                let dark = scheme == .dark
                LinearGradient(
                    stops: [
                        .init(color: colors[0].opacity(0.38), location: 0),
                        .init(color: colors[1].opacity(0.22), location: 0.26),
                        .init(color: colors[2].opacity(0.09), location: 0.62),
                        .init(color: .clear, location: 1),
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                if let ambient = treatment.ambient {
                    Color.clear.overlay {
                        Image(decorative: ambient, scale: 1)
                            .resizable()
                            .scaledToFill()
                    }
                    .saturation(dark ? 1.18 : 1.05)
                    .opacity(dark ? 0.24 : 0.16)
                    .mask(LinearGradient(colors: [.white, .clear], startPoint: .leading, endPoint: .trailing))
                }
                LinearGradient(
                    colors: [.clear, (dark ? Color.black : Color.white).opacity(dark ? 0.2 : 0.32), .clear],
                    startPoint: .leading, endPoint: .trailing
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(.capsule)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ToolbarRecord: View {
    let treatment: CoverTreatment?
    let isHovered: Bool
    let motion: Bool

    var body: some View {
        ZStack {
            if let treatment {
                Image(decorative: treatment.image, scale: 1)
                    .resizable()
                    .aspectRatio(1, contentMode: .fill)
                    .id(treatment.id)
                    .transition(.opacity)
            } else {
                PlaceholderArtwork()
            }
        }
        .animation(motion ? NowPlayingDisplay.coverFade : nil, value: treatment?.id)
        .scaleEffect(isHovered && motion ? 1.065 : 1)
        .clipShape(.circle)
        .overlay {
            Circle().strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(isHovered ? 0.95 : 0.6), .white.opacity(0.08), .black.opacity(0.24)],
                    startPoint: .top, endPoint: .bottom
                ),
                lineWidth: isHovered ? 1 : Stroke.hairline
            )
        }
        .animation(motion ? Motion.quick : nil, value: isHovered)
    }
}
#endif
