import Foundation

struct WaterDay: Codable, Equatable {
    var glasses: Int
    var goal: Int

    var completed: Bool { glasses >= goal }
    var progress: Double { goal > 0 ? min(Double(glasses) / Double(goal), 1) : 0 }
}

struct WaterLog: Codable, Equatable {
    private(set) var days: [String: WaterDay] = [:]
    private static let kept = 30

    static func key(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func glasses(on date: Date, calendar: Calendar = .current) -> Int {
        days[Self.key(date, calendar: calendar)]?.glasses ?? 0
    }

    mutating func add(_ amount: Int, on date: Date, goal: Int, calendar: Calendar = .current) {
        let total = max(glasses(on: date, calendar: calendar) + amount, 0)
        days[Self.key(date, calendar: calendar)] = WaterDay(glasses: total, goal: goal)
        for old in days.keys.sorted().dropLast(Self.kept) { days[old] = nil }
    }

    func week(endingOn date: Date, goal: Int, calendar: Calendar = .current) -> [WaterDay] {
        (0..<7).reversed().map { back in
            let day = calendar.date(byAdding: .day, value: -back, to: date) ?? date
            let saved = days[Self.key(day, calendar: calendar)]
            if back == 0 { return WaterDay(glasses: saved?.glasses ?? 0, goal: goal) }
            return saved ?? WaterDay(glasses: 0, goal: goal)
        }
    }
}
