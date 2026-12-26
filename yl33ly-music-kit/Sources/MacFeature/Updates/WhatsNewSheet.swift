#if os(macOS)
import AppKit
import SwiftUI
import Tokens
import yl33lyMusicCore

struct WhatsNewSheet: View {
    let notes: WhatsNew.Notes

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isRevealed = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Form {
                ForEach(notes.sections) { section in
                    Section(section.kind.title) {
                        ForEach(section.entries) { entry in
                            ReleaseNoteRow(entry: entry)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            actions
        }
        .frame(width: Self.width, height: height)
        .tint(Palette.accent)
        .onExitCommand { dismiss() }
        .onAppear(perform: reveal)
    }

    private var header: some View {
        VStack(spacing: Spacing.m) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: Self.iconSide, height: Self.iconSide)
                .scaleEffect(isRevealed ? 1 : Self.hiddenScale)
                .opacity(isRevealed ? 1 : 0)
                .accessibilityHidden(true)
            Text("What’s New in\n**yl33ly Music**")
                .font(.largeTitle)
                .tracking(-0.4)
                .multilineTextAlignment(.center)
            Text("Version \(notes.version)")
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .padding(.top, Spacing.xxl)
        .padding(.horizontal, Spacing.xxl)
        .padding(.bottom, Spacing.s)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var actions: some View {
        HStack(spacing: Spacing.m) {
            Button {
                dismiss()
                openWindow(id: ReleaseNotesWindow.id)
            } label: {
                Text("All Release Notes")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            Button {
                dismiss()
            } label: {
                Text("Continue")
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.white)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.control)
            .keyboardShortcut(.defaultAction)
        }
        .controlSize(.extraLarge)
        .fontWeight(.semibold)
        .padding(.horizontal, Spacing.xl)
        .padding(.top, Spacing.m)
        .padding(.bottom, Spacing.xl)
    }

    private var height: CGFloat {
        let rows = notes.sections.reduce(0) { $0 + $1.entries.count }
        let content = CGFloat(rows) * Self.rowHeight + CGFloat(notes.sections.count) * Self.sectionHeight
        return min(Self.maximumHeight, Self.chromeHeight + content)
    }

    private func reveal() {
        guard !isRevealed else { return }
        if reduceMotion {
            isRevealed = true
        } else {
            withAnimation(.spring(duration: 0.9, bounce: 0.25).delay(0.1)) { isRevealed = true }
        }
    }

    private static let width: CGFloat = 500
    private static let maximumHeight: CGFloat = 680
    private static let chromeHeight: CGFloat = 370
    private static let rowHeight: CGFloat = 56
    private static let sectionHeight: CGFloat = 44
    private static let iconSide: CGFloat = 96
    private static let hiddenScale: CGFloat = 0.85
}

struct ReleaseNoteRow: View {
    let entry: Changelog.Entry

    var body: some View {
        let isHighlight = entry.kind.isHighlight
        HStack(spacing: Spacing.m) {
            Image(systemName: entry.systemImage)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: Self.glyph, weight: .semibold))
                .foregroundStyle(isHighlight ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                .frame(width: Self.side, height: Self.side)
                .background(
                    isHighlight ? AnyShapeStyle(Palette.control.gradient) : AnyShapeStyle(.quaternary),
                    in: .rect(cornerRadius: Radius.thumbnail, style: .continuous)
                )
                .accessibilityHidden(true)
            Text(entry.styled)
                .foregroundStyle(isHighlight ? .primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Spacing.xxs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(entry.kind.title): \(entry.text)"))
    }

    private static let side: CGFloat = 24
    private static let glyph: CGFloat = 12
}

struct ReleaseNotesGlow: View {
    var body: some View {
        LinearGradient(colors: [Palette.control.opacity(Self.strength), .clear], startPoint: .top, endPoint: .bottom)
            .frame(height: Self.height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private static let strength = 0.16
    private static let height: CGFloat = 260
}

extension View {
    func whatsNewSheet(stage: AppModel.Stage) -> some View {
        modifier(WhatsNewPresentation(stage: stage))
    }
}

private struct WhatsNewPresentation: ViewModifier {
    let stage: AppModel.Stage

    @State private var whatsNew = WhatsNew()

    func body(content: Content) -> some View {
        content
            .onChange(of: stage, initial: true) { whatsNew.update(for: stage) }
            .sheet(item: $whatsNew.notes) { notes in
                WhatsNewSheet(notes: notes)
            }
    }
}
#endif
