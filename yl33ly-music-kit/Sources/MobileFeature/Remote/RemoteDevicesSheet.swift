#if os(iOS)
import DesignSystem
import RemoteLink
import yl33lyMusicCore
import SwiftUI
import Tokens
import UIKit

struct RemoteDevicesSheet: View {
    let session: AppModel.Session

    @Environment(\.dismiss) private var dismiss
    @State private var remote = RemoteControl.shared
    @State private var isMoving = false
    @State private var failures = 0

    private static var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    static func symbol(for name: String) -> String {
        name.localizedCaseInsensitiveContains("book") ? "laptopcomputer" : "desktopcomputer"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    localRow
                    ForEach(remote.devices) { device in
                        deviceRow(device)
                    }
                } footer: {
                    Text("Macs in the same network that are signed in with the same account appear here.")
                }
                moveSection
            }
            .navigationTitle("Devices")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .animation(Motion.standard, value: remote.devices.map(\.id))
        }
        .presentationDetents([.medium, .large])
        .tint(Palette.control)
        .sensoryFeedback(.error, trigger: failures)
    }

    // MARK: - Devices

    private var localRow: some View {
        let playback = session.playback
        let radio = session.radio
        let detail = radio.station?.name ?? playback.track.map { Self.summary(title: $0.title, artist: $0.artist) }
        return row(
            symbol: Self.isPad ? "ipad" : "iphone",
            title: Self.isPad ? String(localized: "This iPad") : String(localized: "This iPhone"),
            detail: detail ?? String(localized: "Not Playing"),
            isPlaying: playback.isPlaying || radio.isPlaying,
            isSelected: remote.active == nil
        ) {
            LiveLevelIndicator(isAnimating: true, levels: (radio.isActive ? radio.spectrum : playback.spectrum).levels)
        } action: {
            remote.showLocal()
            dismiss()
        }
    }

    private func deviceRow(_ device: RemoteDevice) -> some View {
        let player = device.player
        let detail = player.track.map { Self.summary(title: $0.title, artist: $0.artist) }
        return row(
            symbol: Self.symbol(for: device.name),
            title: device.name,
            detail: detail ?? String(localized: "Ready"),
            isPlaying: player.isPlaying,
            isSelected: remote.active?.id == device.id
        ) {
            RemoteLevelIndicator(device: device)
        } action: {
            remote.select(device)
            dismiss()
        }
    }

    private static func summary(title: String, artist: String) -> String {
        artist.isEmpty ? title : "\(title) · \(artist)"
    }

    private func row(
        symbol: String, title: String, detail: String, isPlaying: Bool, isSelected: Bool,
        @ViewBuilder indicator: () -> some View, action: @escaping () -> Void
    ) -> some View {
        let indicator = indicator()
        return Button(action: action) {
            HStack(spacing: Spacing.m) {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    .frame(width: CoverMetric.row, height: CoverMetric.row)
                    .background(.fill.tertiary, in: .rect(cornerRadius: Radius.tile, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(verbatim: title)
                        .foregroundStyle(.primary)
                    HStack(spacing: Spacing.xs) {
                        if isPlaying {
                            indicator
                                .frame(width: Self.levelSide, height: Self.levelSide)
                                .accessibilityHidden(true)
                        }
                        Text(verbatim: detail)
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                Spacer(minLength: Spacing.s)
                if isSelected {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Moving Playback

    @ViewBuilder
    private var moveSection: some View {
        if let device = remote.active {
            if device.player.track != nil, !device.player.isLive {
                Section {
                    Button {
                        move { await remote.moveHere(from: device, session: session) }
                    } label: {
                        Label(
                            Self.isPad ? String(localized: "Continue on This iPad") : String(localized: "Continue on This iPhone"),
                            systemImage: "arrow.down.left.circle.fill"
                        )
                    }
                    .disabled(isMoving)
                } footer: {
                    moveFooter(Text("The queue and the position move along, and the Mac pauses."))
                }
            }
        } else if session.playback.track != nil, session.radio.station == nil, !remote.devices.isEmpty {
            Section {
                ForEach(remote.devices) { device in
                    Button {
                        move { await remote.move(to: device, session: session) }
                    } label: {
                        Label("Continue on \(device.name)", systemImage: "arrow.up.right.circle.fill")
                    }
                    .disabled(isMoving)
                }
            } footer: {
                moveFooter(Text("The queue and the position move along, and this device pauses."))
            }
        }
    }

    @ViewBuilder
    private func moveFooter(_ text: Text) -> some View {
        if failures > 0 {
            Text("Playback couldn’t be moved. The song may be missing from the other library.")
                .foregroundStyle(Palette.error)
        } else {
            text
        }
    }

    private func move(_ operation: @escaping @MainActor () async -> Bool) {
        guard !isMoving else { return }
        isMoving = true
        Task {
            let moved = await operation()
            isMoving = false
            if moved {
                dismiss()
            } else {
                failures += 1
            }
        }
    }

    private static let levelSide: CGFloat = 12
}
#endif
