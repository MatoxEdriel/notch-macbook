import Foundation

final class FileWellnessRepository: WellnessRepository {
    private let store: JSONFileStore<WellnessData>

    init(store: JSONFileStore<WellnessData> = .appSupport("wellness.json")) {
        self.store = store
    }

    func load() -> WellnessData { store.load() ?? WellnessData() }

    func save(_ data: WellnessData) {
        do { try store.save(data) } catch { NSLog("NotchBar: no se pudo guardar el bienestar: \(error)") }
    }
}
