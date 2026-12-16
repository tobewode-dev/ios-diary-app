import Foundation
import Observation

@Observable
final class DiaryStore {
    private(set) var entries: [DiaryEntry] = []

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.fileURL = documents.appendingPathComponent("diary_entries.json")
        }
        load()
    }

    var allTags: [String] {
        let tags = Set(entries.flatMap(\.tags))
        return tags.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func filteredEntries(searchText: String, mood: Mood?) -> [DiaryEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return entries.filter { entry in
            if let mood, entry.mood != mood {
                return false
            }

            if query.isEmpty {
                return true
            }

            return entry.title.localizedCaseInsensitiveContains(query)
                || entry.content.localizedCaseInsensitiveContains(query)
                || entry.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    func addEntry(_ entry: DiaryEntry) {
        var newEntry = entry
        let now = Date()
        newEntry.createdAt = now
        newEntry.updatedAt = now
        entries.append(newEntry)
        sortAndSave()
    }

    func updateEntry(_ entry: DiaryEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        var updated = entry
        updated.updatedAt = Date()
        entries[index] = updated
        sortAndSave()
    }

    func deleteEntry(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    private func sortAndSave() {
        entries.sort { $0.date > $1.date }
        save()
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            entries = []
            return
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            entries = try decoder.decode([DiaryEntry].self, from: data)
            entries.sort { $0.date > $1.date }
        } catch {
            entries = []
        }
    }

    private func save() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(entries)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        } catch {
            // Ignore write errors in UI layer
        }
    }
}
