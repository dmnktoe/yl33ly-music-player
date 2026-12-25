#if os(macOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ReleaseNotesWindow: View {
    private let releases = Changelog.bundled.releases

    var body: some View {
        Form {
            ForEach(releases) { release in
                Section {
                    if let summary = release.styledSummary {
                        Text(summary)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(release.entries) { entry in
                        ReleaseNoteRow(entry: entry)
                    }
                } header: {
                    ReleaseHeader(release: release)
                }
            }
            Section {
                Link("View on GitHub", destination: AppProfile.releasesURL)
                    .buttonStyle(.accentLink)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(alignment: .top) { ReleaseNotesGlow() }
        .frame(minWidth: Self.minimumWidth, minHeight: Self.minimumHeight)
    }

    private static let minimumWidth: CGFloat = 420
    private static let minimumHeight: CGFloat = 360
}

private struct ReleaseHeader: View {
    let release: Changelog.Release

    private var isInstalled: Bool { release.version == AppProfile.version }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            Text(verbatim: release.version)
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
                .monospacedDigit()
            if let date = release.date {
                Text(date, format: .dateTime.day().month(.wide).year())
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: Spacing.s)
            if isInstalled {
                Text("Installed")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.control)
                    .padding(.horizontal, Spacing.s)
                    .padding(.vertical, Spacing.xxs)
                    .background(Palette.control.opacity(Self.badgeFill), in: .capsule)
            }
        }
        .padding(.top, Spacing.s)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private static let badgeFill = 0.14
}

extension ReleaseNotesWindow {
    static let id = "release-notes"
}
#endif
