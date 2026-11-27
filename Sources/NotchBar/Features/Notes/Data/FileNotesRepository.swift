import Foundation

final class FileNotesRepository: NotesRepository {
    private let store: JSONFileStore<[Note]>

    init(store: JSONFileStore<[Note]> = .appSupport("notes.json")) {
        self.store = store
    }

    func load() -> [Note] { store.load() ?? [] }

    func save(_ notes: [Note]) {
        do { try store.save(notes) } catch { NSLog("NotchBar: no se pudieron guardar las notas: \(error)") }
    }
}
