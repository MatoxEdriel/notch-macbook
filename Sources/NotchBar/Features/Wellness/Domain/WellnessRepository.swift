import Foundation

struct WellnessData: Codable, Equatable {
    var config = WellnessConfig()
    var water = WaterLog()
}

protocol WellnessRepository: Sendable {
    func load() -> WellnessData
    func save(_ data: WellnessData)
}
