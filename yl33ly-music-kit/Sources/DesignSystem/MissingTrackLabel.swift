import SwiftUI
import Tokens

public struct MissingTrackLabel: View {
    let number: String
    let title: String
    let duration: Int?

    @Environment(\.trackLabelStyle) private var style

    public init(number: String, title: String, duration: Int?) {
        self.number = number
        self.title = title
        self.duration = duration
    }

    public var body: some View {
        HStack(spacing: Spacing.m) {
            Text(verbatim: number)
                .font(.subheadline)
                .monospacedDigit()
                .frame(width: TrackLabelStyle.numberWidth)
            Text(verbatim: title)
                .transformEnvironment(\.font) { font in
                    if let title = style.titleFont { font = title }
                }
            Spacer(minLength: Spacing.s)
            if style.showsDuration, let duration {
                Text(Formats.trackTime(seconds: duration))
                    .font(style.subtitleFont)
                    .monospacedDigit()
            }
        }
        .lineLimit(1)
        .foregroundStyle(.secondary)
        .padding(.vertical, style.verticalPadding)
    }
}
