#if os(iOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ReleaseNotesScreen: View {
    private let releases = Changelog.bundled.releases

    var body: some View {
        List {
            ForEach(releases) { release in
                Section {
                    if let summary = release.styledSummary {
                        Text(summary)
                            .font(.subheadline)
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
                ExternalLinkRow(
                    title: String(localized: "View on GitHub"), systemImage: "chevron.left.forwardslash.chevron.right",
                    color: .black, destination: AppProfile.releasesURL
                )
            }
        }
        .listStyle(.insetGrouped)
        .tint(Palette.control)
        .navigationTitle("Release Notes")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ReleaseHeader: View {
    let release: Changelog.Release

    private var isInstalled: Bool { release.version == AppProfile.version }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            Text(verbatim: release.version)
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)
                .monospacedDigit()
            if let date = release.date {
                Text(date, format: .dateTime.day().month().year())
                    .font(.subheadline)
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
        .textCase(nil)
        .padding(.bottom, Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private static let badgeFill = 0.14
}
#endif
