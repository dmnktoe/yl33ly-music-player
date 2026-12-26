#if os(iOS)
import SwiftUI
import Tokens
import yl33lyMusicCore

struct TabsScreen: View {
    let choice: TabChoice
    let limit: Int
    let save: (TabChoice) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draft: TabChoice
    @State private var editMode: EditMode = .active

    init(choice: TabChoice, limit: Int, save: @escaping (TabChoice) -> Void) {
        self.choice = choice
        self.limit = limit
        self.save = save
        _draft = State(initialValue: choice)
    }

    private var isFull: Bool { draft.pages.count >= limit }

    var body: some View {
        List {
            preview
            chosenTabs
            otherTabs
            Section {
                Button("Reset to Default") { change { draft = .standard } }
                    .disabled(draft == .standard)
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle("Tabs")
        .navigationBarTitleDisplayMode(.inline)
        .interactiveDismissDisabled(draft != choice)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    save(draft)
                    dismiss()
                }
            }
        }
    }

    private var preview: some View {
        Section {
            TabBarPreview(pages: Array(draft.pages.prefix(limit)))
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        } header: {
            Text("In the Tab Bar")
        } footer: {
            Text("Home, Library and Search always stay.")
        }
    }

    private var chosenTabs: some View {
        Section {
            if draft.pages.isEmpty {
                Text("No tabs chosen")
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(draft.pages.enumerated()), id: \.element) { index, page in
                HStack {
                    Label(page.title, systemImage: page.systemImage)
                    if index >= limit {
                        Spacer()
                        Text("Wide Layout")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onMove { source, destination in
                draft.pages.move(fromOffsets: source, toOffset: destination)
            }
            .onDelete { offsets in
                draft.pages.remove(atOffsets: offsets)
            }
        } header: {
            HStack {
                Text("Your Tabs")
                Spacer()
                Text("\(min(draft.pages.count, limit)) of \(limit)")
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)
        } footer: {
            if isFull {
                Text("All places are taken. Remove a tab to add another one.")
            } else {
                Text("Up to \(limit) tabs fit between Library and Search.")
            }
        }
    }

    @ViewBuilder
    private var otherTabs: some View {
        let others = LibraryPage.allCases.filter { !draft.pages.contains($0) }
        if !others.isEmpty {
            Section("More Tabs") {
                ForEach(others) { page in
                    Button {
                        guard !isFull else { return }
                        change { draft.pages.append(page) }
                    } label: {
                        HStack {
                            Label(page.title, systemImage: page.systemImage)
                                .foregroundStyle(isFull ? .secondary : .primary)
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(isFull ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.green))
                                .font(.title3)
                                .accessibilityHidden(true)
                        }
                    }
                    .disabled(isFull)
                    .accessibilityHint(isFull ? Text("All places are taken. Remove a tab to add another one.") : Text("Adds the tab"))
                }
            }
        }
    }

    private func change(_ edit: () -> Void) {
        withAnimation(reduceMotion ? nil : Motion.standard, edit)
    }
}

private struct TabBarPreview: View {
    let pages: [LibraryPage]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Spacing.s) {
            HStack(spacing: 0) {
                item(Text("Home"), systemImage: LibrarySection.homeSymbol)
                item(Text("Library"), systemImage: "square.stack.fill")
                ForEach(pages) { page in
                    item(Text(verbatim: page.title), systemImage: page.systemImage)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Spacing.s)
            .frame(height: Self.height)
            .background(Color(.secondarySystemGroupedBackground), in: .capsule)
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.semibold))
                .frame(width: Self.height, height: Self.height)
                .background(Color(.secondarySystemGroupedBackground), in: .circle)
        }
        .animation(reduceMotion ? nil : Motion.standard, value: pages)
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityHidden(true)
    }

    private func item(_ title: Text, systemImage: String) -> some View {
        VStack(spacing: Spacing.xxs) {
            Image(systemName: systemImage)
                .font(.body)
                .frame(height: Self.iconHeight)
            title
                .font(.caption2)
                .lineLimit(1)
                .minimumScaleFactor(Self.titleMinimumScale)
        }
        .frame(maxWidth: .infinity)
    }

    private static let height: CGFloat = 58
    private static let iconHeight: CGFloat = 22
    private static let titleMinimumScale = 0.7
}
#endif
