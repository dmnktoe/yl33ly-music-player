#if os(macOS)
import AVKit
import SwiftUI
import yl33lyMusicCore

struct RoutePickerButton: View {
    let radio: RadioPlayer

    var body: some View {
        Image(systemName: "airplay.audio")
            .font(.system(size: 16, weight: .semibold))
            .frame(width: PlayerToolbarMetrics.buttonWidth, height: NowPlayingDisplay.height)
            .accessibilityHidden(true)
            .overlay { RoutePicker(player: radio.player) }
            .modifier(ToolbarHover())
            .help("Output Device")
            .accessibilityLabel("Output Device")
    }
}

private struct RoutePicker: NSViewRepresentable {
    let player: AVPlayer?

    func makeNSView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.isRoutePickerButtonBordered = false
        for state in [AVRoutePickerView.ButtonState.normal, .normalHighlighted, .active, .activeHighlighted] {
            view.setRoutePickerButtonColor(.clear, for: state)
        }
        view.player = player
        return view
    }

    func updateNSView(_ view: AVRoutePickerView, context: Context) {
        if view.player !== player { view.player = player }
    }
}
#endif
