import Foundation

struct Note: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var created = Date()
}
