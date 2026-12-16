import Foundation
import SwiftUI

enum Mood: String, Codable, CaseIterable, Identifiable, Hashable {
    case happy
    case calm
    case grateful
    case excited
    case reflective
    case tired
    case stressed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .happy: return "Happy"
        case .calm: return "Calm"
        case .grateful: return "Grateful"
        case .excited: return "Excited"
        case .reflective: return "Reflective"
        case .tired: return "Tired"
        case .stressed: return "Stressed"
        }
    }

    var emoji: String {
        switch self {
        case .happy: return "😊"
        case .calm: return "😌"
        case .grateful: return "🙏"
        case .excited: return "✨"
        case .reflective: return "🌙"
        case .tired: return "😴"
        case .stressed: return "😵‍💫"
        }
    }

    var color: Color {
        switch self {
        case .happy: return .yellow
        case .calm: return .teal
        case .grateful: return .pink
        case .excited: return .orange
        case .reflective: return .indigo
        case .tired: return .blue
        case .stressed: return .red
        }
    }
}

struct DiaryEntry: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var content: String
    var date: Date
    var mood: Mood
    var tags: [String]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        content: String,
        date: Date = Date(),
        mood: Mood = .calm,
        tags: [String] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.date = date
        self.mood = mood
        self.tags = tags
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untitled Entry" : trimmed
    }
}
