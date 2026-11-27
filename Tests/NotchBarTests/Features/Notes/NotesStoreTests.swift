import Testing
import Foundation
@testable import NotchBar

final class InMemoryNotesRepository: NotesRepository, @unchecked Sendable {
    var saved: [Note]
    init(_ notes: [Note] = []) { saved = notes }
    func load() -> [Note] { saved }
    func save(_ notes: [Note]) { saved = notes }
}

@MainActor
struct NotesStoreTests {
    @Test func loadsAndPersistsThroughRepository() {
        let repo = InMemoryNotesRepository([Note(text: "vieja")])
        let store = NotesStore(repository: repo)
        #expect(store.notes.map(\.text) == ["vieja"])
        store.draft = "  nueva  "
        store.addDraft()
        #expect(repo.saved.map(\.text) == ["nueva", "vieja"])
        #expect(store.draft.isEmpty)
        store.remove(store.notes[1])
        #expect(repo.saved.map(\.text) == ["nueva"])
    }

    @Test func blankDraftIsIgnored() {
        let repo = InMemoryNotesRepository()
        let store = NotesStore(repository: repo)
        store.draft = "   "
        store.addDraft()
        #expect(repo.saved.isEmpty)
    }
}
