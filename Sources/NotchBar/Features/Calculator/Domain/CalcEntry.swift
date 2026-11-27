import Foundation

struct CalcEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    let expression: String
    let result: String
}
