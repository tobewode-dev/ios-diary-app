import SwiftUI

struct MoodFilterBar: View {
    @Binding var selectedMood: Mood?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    title: "All",
                    emoji: nil,
                    tint: .accentColor,
                    isSelected: selectedMood == nil
                ) {
                    withAnimation(.snappy) {
                        selectedMood = nil
                    }
                }

                ForEach(Mood.allCases) { mood in
                    FilterChip(
                        title: mood.label,
                        emoji: mood.emoji,
                        tint: mood.color,
                        isSelected: selectedMood == mood
                    ) {
                        withAnimation(.snappy) {
                            selectedMood = (selectedMood == mood) ? nil : mood
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        }
    }
}

private struct FilterChip: View {
    let title: String
    let emoji: String?
    let tint: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let emoji {
                    Text(emoji)
                        .font(.subheadline)
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? tint.opacity(0.2) : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(isSelected ? tint : Color(.separator).opacity(0.35), lineWidth: isSelected ? 1.5 : 0.5)
            )
            .foregroundStyle(isSelected ? .primary : .secondary)
        }
        .buttonStyle(.plain)
    }
}

struct EntryRowView: View {
    let entry: DiaryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                Text(entry.mood.emoji)
                    .font(.title3)
                    .frame(width: 36, height: 36)
                    .background(entry.mood.color.opacity(0.16), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.displayTitle)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                        Text("·")
                        Text(entry.mood.label)
                            .foregroundStyle(entry.mood.color)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            let trimmedContent = entry.content.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedContent.isEmpty {
                Text(trimmedContent)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }

            if !entry.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(entry.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color(.tertiarySystemFill), in: Capsule())
                        }
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }
}
