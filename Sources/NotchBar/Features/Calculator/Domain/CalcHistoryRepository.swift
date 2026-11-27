import Foundation

protocol CalcHistoryRepository: AnyObject {
    func load() -> [CalcEntry]
    func save(_ history: [CalcEntry])
}
