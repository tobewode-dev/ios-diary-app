import SwiftUI

struct EntryDetailView: View {
    @Environment(DiaryStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let entryID: UUID

    @State private var isShowingEditor = false
    @State private var isShowingDeleteConfirmation = false

    private var entry: DiaryEntry? {
        store.entries.first { $0.id == entryID }
    }

    var body: some View {
        Group {
            if let entry {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        headerSection(for: entry)

                        Divider()

                        let trimmedContent = entry.content.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmedContent.isEmpty {
                            Text("No written content.")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                                .italic()
                        } else {
                            Text(trimmedContent)
                                .font(.body)
                                .lineSpacing(5)
                                .foregroundStyle(.primary)
                                .textSelection(.enabled)
                        }

                        if !entry.tags.isEmpty {
                            tagsSection(for: entry)
                        }
                    }
                    .padding(20)
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle(entry.date.formatted(date: .abbreviated, time: .omitted))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button("Edit") {
                            isShowingEditor = true
                        }

                        Button(role: .destructive) {
                            isShowingDeleteConfirmation = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
                .sheet(isPresented: $isShowingEditor) {
                    EntryEditorView(entry: entry)
                }
                .confirmationDialog(
                    "Delete this entry?",
                    isPresented: $isShowingDeleteConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Delete Entry", role: .destructive) {
                        store.deleteEntry(id: entry.id)
                        dismiss()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This action cannot be undone.")
                }
            } else {
                ContentUnavailableView(
                    "Entry Not Found",
                    systemImage: "book.closed",
                    description: Text("This diary entry may have been deleted.")
                )
            }
        }
    }

    @ViewBuilder
    private func headerSection(for entry: DiaryEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label {
                    Text(entry.mood.label)
                        .font(.subheadline.weight(.medium))
                } icon: {
                    Text(entry.mood.emoji)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(entry.mood.color.opacity(0.16), in: Capsule())
                .foregroundStyle(.primary)

                Spacer()

                Text(entry.date.formatted(date: .omitted, time: .shortened))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(entry.displayTitle)
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)

            Text(entry.date.formatted(date: .complete, time: .omitted))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func tagsSection(for entry: DiaryEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tags")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(entry.tags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                    }
                }
            }
        }
        .padding(.top, 8)
    }
}
