#if os(iOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct WhatsNewSheet: View {
    let notes: WhatsNew.Notes

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsReleaseNotes = false
    @State private var isRevealed = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    header
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: Spacing.xl, leading: Spacing.l, bottom: Spacing.s, trailing: Spacing.l))
                }
                ForEach(notes.sections) { section in
                    Section {
                        ForEach(section.entries) { entry in
                            ReleaseNoteRow(entry: entry)
                        }
                    } header: {
                        Text(verbatim: section.kind.title)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background { backdrop }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom, spacing: 0) { actions }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showsReleaseNotes) {
                ReleaseNotesScreen()
            }
        }
        .tint(Palette.control)
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        VStack(spacing: Spacing.m) {
            Image("BrandIcon")
                .resizable()
                .scaledToFit()
                .frame(width: Self.markSize, height: Self.markSize)
                .clipShape(.rect(cornerRadius: Self.markSize * Self.markRounding, style: .continuous))
                .elevation(.artwork)
                .scaleEffect(isRevealed ? 1 : Self.hiddenScale)
                .opacity(isRevealed ? 1 : 0)
                .padding(.bottom, Spacing.s)
                .accessibilityHidden(true)
                .onAppear(perform: reveal)
            Text("What’s New in\n**yl33ly Music**")
                .font(.largeTitle)
                .tracking(-0.4)
                .multilineTextAlignment(.center)
            Text("Version \(notes.version)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var backdrop: some View {
        Color(.systemGroupedBackground)
            .overlay(alignment: .top) {
                LinearGradient(colors: [Palette.control.opacity(Self.glowStrength), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: Self.glowHeight)
            }
            .ignoresSafeArea()
    }

    private func reveal() {
        guard !isRevealed else { return }
        if reduceMotion {
            isRevealed = true
        } else {
            withAnimation(.spring(duration: 0.9, bounce: 0.25).delay(0.15)) { isRevealed = true }
        }
    }

    private var actions: some View {
        VStack(spacing: Spacing.m) {
            Button {
                dismiss()
            } label: {
                Text("Continue")
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Palette.onAccent)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.extraLarge)
            .fontWeight(.semibold)
            .tint(Palette.accent)
            Button("All Release Notes") { showsReleaseNotes = true }
                .font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.top, Spacing.m)
        .padding(.bottom, Spacing.s)
        .frame(maxWidth: Self.actionsWidth)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    private static let markSize: CGFloat = 88
    private static let markRounding: CGFloat = 0.225
    private static let hiddenScale: CGFloat = 0.85
    private static let glowStrength = 0.16
    private static let glowHeight: CGFloat = 320
    private static let actionsWidth: CGFloat = 480
}

struct ReleaseNoteRow: View {
    let entry: Changelog.Entry

    var body: some View {
        Label {
            Text(entry.styled)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            SettingsIcon(systemImage: entry.systemImage, color: entry.kind.tint)
        }
        .padding(.vertical, Spacing.xxs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: "\(entry.kind.title): \(entry.text)"))
    }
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
