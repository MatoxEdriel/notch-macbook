import Foundation
import SwiftUI

@MainActor
final class NotesStore: ObservableObject {
    @Published private(set) var notes: [Note] = []
    @Published var draft = ""

    private let repository: NotesRepository

    init(repository: NotesRepository = FileNotesRepository()) {
        self.repository = repository
        notes = repository.load()
    }

    func addDraft() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        notes.insert(Note(text: text), at: 0)
        draft = ""
        save()
    }

    func remove(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        save()
    }

    private func save() {
        repository.save(notes)
    }
}
