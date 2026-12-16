import SwiftUI

struct ContentView: View {
    @Environment(DiaryStore.self) private var store

    @State private var searchText = ""
    @State private var selectedMood: Mood?
    @State private var isShowingNewEntry = false

    private var filteredEntries: [DiaryEntry] {
        store.filteredEntries(searchText: searchText, mood: selectedMood)
    }

    private var groupedSections: [(title: String, entries: [DiaryEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredEntries) { entry in
            calendar.dateInterval(of: .month, for: entry.date)?.start ?? entry.date
        }

        return grouped.keys.sorted(by: >).map { monthStart in
            let title = monthStart.formatted(.dateTime.month(.wide).year())
            let items = (grouped[monthStart] ?? []).sorted { $0.date > $1.date }
            return (title: title, entries: items)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !store.entries.isEmpty {
                    MoodFilterBar(selectedMood: $selectedMood)
                        .background(Color(.systemGroupedBackground))
                }

                if store.entries.isEmpty {
                    ContentUnavailableView {
                        Label("No Diary Entries", systemImage: "book.pages")
                    } description: {
                        Text("Capture your thoughts, moods, and daily moments.")
                    } actions: {
                        Button("Write First Entry") {
                            isShowingNewEntry = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
                } else if filteredEntries.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemGroupedBackground))
                } else {
                    List {
                        ForEach(groupedSections, id: \.title) { section in
                            Section(section.title) {
                                ForEach(section.entries) { entry in
                                    NavigationLink(value: entry.id) {
                                        EntryRowView(entry: entry)
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            store.deleteEntry(id: entry.id)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Diary")
            .searchable(text: $searchText, prompt: "Search titles, notes, or tags")
            .navigationDestination(for: UUID.self) { entryID in
                EntryDetailView(entryID: entryID)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingNewEntry = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel("New Entry")
                }
            }
            .sheet(isPresented: $isShowingNewEntry) {
                EntryEditorView()
            }
        }
    }
}
