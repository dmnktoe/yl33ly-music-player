#if os(iOS)
import DesignSystem
import SwiftUI

struct RemoteLevelIndicator: View {
    let device: RemoteDevice

    var body: some View {
        let isPlaying = device.player.isPlaying
        LiveLevelIndicator(isAnimating: isPlaying, levels: device.levels)
            .task(id: isPlaying) {
                if isPlaying { await device.followLevels() }
            }
    }
}
#endif
