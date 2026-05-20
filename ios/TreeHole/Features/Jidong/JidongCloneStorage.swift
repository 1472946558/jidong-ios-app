import Foundation

struct JidongCloneNote: Identifiable, Codable, Hashable {
    let id: UUID
    let content: String
    let createdAt: Date
    let updatedAt: Date?

    init(id: UUID = UUID(), content: String, createdAt: Date = .now, updatedAt: Date? = nil) {
        self.id = id
        self.content = content
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

enum JidongCloneStorage {
    private static let storageKey = "jidong.clone.notes"
    private static let hiddenStorageKey = "jidong.clone.hiddenNoteIDs"
    private static let defaults = UserDefaults.standard

    static func loadNotes() -> [JidongCloneNote] {
        let hiddenIDs = loadHiddenNoteIDs()
        return loadStoredNotes()
            .filter { !hiddenIDs.contains($0.id) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    static func hiddenNoteCount() -> Int {
        loadHiddenNoteIDs().count
    }

    static func addNote(content: String) {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanContent.isEmpty else { return }
        var notes = loadStoredNotes()
        notes.insert(JidongCloneNote(content: cleanContent), at: 0)
        save(notes)
    }

    static func updateNote(id: UUID, content: String) -> Bool {
        let cleanContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanContent.isEmpty else { return false }
        var notes = loadStoredNotes()
        guard let index = notes.firstIndex(where: { $0.id == id }) else { return false }
        let current = notes[index]
        notes[index] = JidongCloneNote(
            id: current.id,
            content: cleanContent,
            createdAt: current.createdAt,
            updatedAt: .now
        )
        save(notes)
        return true
    }

    static func deleteNote(id: UUID) {
        var notes = loadStoredNotes()
        notes.removeAll { $0.id == id }
        save(notes)

        var hiddenIDs = loadHiddenNoteIDs()
        hiddenIDs.remove(id)
        defaults.set(hiddenIDs.map(\.uuidString), forKey: hiddenStorageKey)
    }

    static func save(_ notes: [JidongCloneNote]) {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        defaults.set(data, forKey: storageKey)
    }

    static func hideNote(id: UUID) {
        var hiddenIDs = loadHiddenNoteIDs()
        hiddenIDs.insert(id)
        defaults.set(hiddenIDs.map(\.uuidString), forKey: hiddenStorageKey)
    }

    static func restoreHiddenNotes() {
        defaults.removeObject(forKey: hiddenStorageKey)
    }

    static func clearAll() {
        defaults.removeObject(forKey: storageKey)
        defaults.removeObject(forKey: hiddenStorageKey)
    }

    private static func loadHiddenNoteIDs() -> Set<UUID> {
        guard let rawIDs = defaults.array(forKey: hiddenStorageKey) as? [String] else {
            return []
        }
        return Set(rawIDs.compactMap(UUID.init(uuidString:)))
    }

    private static func loadStoredNotes() -> [JidongCloneNote] {
        guard let data = defaults.data(forKey: storageKey),
              let notes = try? JSONDecoder().decode([JidongCloneNote].self, from: data) else {
            return []
        }
        return notes
    }
}
