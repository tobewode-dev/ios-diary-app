import SwiftUI

struct EntryEditorView: View {
    @Environment(DiaryStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let existingEntry: DiaryEntry?

    @State private var title: String
    @State private var content: String
    @State private var date: Date
    @State private var mood: Mood
    @State private var tags: [String]
    @State private var newTagText: String = ""

    init(entry: DiaryEntry? = nil) {
        self.existingEntry = entry
        _title = State(initialValue: entry?.title ?? "")
        _content = State(initialValue: entry?.content ?? "")
        _date = State(initialValue: entry?.date ?? Date())
        _mood = State(initialValue: entry?.mood ?? .calm)
        _tags = State(initialValue: entry?.tags ?? [])
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title & Date") {
                    TextField("Entry title", text: $title)
                        .font(.headline)

                    DatePicker("Date & Time", selection: $date)
                }

                Section("Mood") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Mood.allCases) { item in
                                Button {
                                    mood = item
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(item.emoji)
                                            .font(.title2)
                                        Text(item.label)
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(mood == item ? .primary : .secondary)
                                    }
                                    .frame(width: 68, height: 60)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(mood == item ? item.color.opacity(0.2) : Color(.tertiarySystemGroupedBackground))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(mood == item ? item.color : .clear, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Journal") {
                    ZStack(alignment: .topLeading) {
                        if content.isEmpty {
                            Text("Write your thoughts...")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }

                        TextEditor(text: $content)
                            .frame(minHeight: 180)
                    }
                }

                Section("Tags (Optional)") {
                    HStack {
                        TextField("Add a tag (e.g. travel, work)", text: $newTagText)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onSubmit(addTag)

                        Button("Add", action: addTag)
                            .disabled(normalizedTag(newTagText).isEmpty)
                    }

                    if !tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(tags, id: \.self) { tag in
                                    HStack(spacing: 4) {
                                        Text("#\(tag)")
                                            .font(.subheadline)
                                        Button {
                                            tags.removeAll { $0 == tag }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color(.tertiarySystemFill), in: Capsule())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle(existingEntry == nil ? "New Entry" : "Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveEntry()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
        }
    }

    private func normalizedTag(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
    }

    private func addTag() {
        let tag = normalizedTag(newTagText)
        guard !tag.isEmpty else { return }
        if !tags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
            tags.append(tag)
        }
        newTagText = ""
    }

    private func saveEntry() {
        if !normalizedTag(newTagText).isEmpty {
            addTag()
        }

        if var updated = existingEntry {
            updated.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
            updated.content = content.trimmingCharacters(in: .whitespacesAndNewlines)
            updated.date = date
            updated.mood = mood
            updated.tags = tags
            store.updateEntry(updated)
        } else {
            let entry = DiaryEntry(
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                content: content.trimmingCharacters(in: .whitespacesAndNewlines),
                date: date,
                mood: mood,
                tags: tags
            )
            store.addEntry(entry)
        }

        dismiss()
    }
}
