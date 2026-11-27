import Foundation

protocol NotesRepository: AnyObject {
    func load() -> [Note]
    func save(_ notes: [Note])
}
