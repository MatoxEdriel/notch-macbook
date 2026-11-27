import Foundation

final class FileCalcHistoryRepository: CalcHistoryRepository {
    private let store: JSONFileStore<[CalcEntry]>

    init(store: JSONFileStore<[CalcEntry]> = .appSupport("calculator.json")) {
        self.store = store
    }

    func load() -> [CalcEntry] { store.load() ?? [] }

    func save(_ history: [CalcEntry]) {
        do { try store.save(history) } catch { NSLog("NotchBar: no se pudo guardar el historial de la calculadora: \(error)") }
    }
}
