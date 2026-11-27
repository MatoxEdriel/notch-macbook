import Testing
import Foundation
@testable import NotchBar

struct JSONFileStoreTests {
    func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("data.json")
    }

    @Test func missingFileLoadsNil() {
        let store = JSONFileStore<[String]>(url: tempURL())
        #expect(store.load() == nil)
    }

    @Test func saveCreatesFolderAndRoundTrips() throws {
        let url = tempURL()
        let store = JSONFileStore<[String]>(url: url)
        try store.save(["a", "b"])
        #expect(JSONFileStore<[String]>(url: url).load() == ["a", "b"])
    }
}
