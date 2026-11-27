import Foundation

enum Reminder: Hashable { case stand, water }

struct ReminderEngine {
    static let awayLimit: TimeInterval = 5 * 60
    static let snoozeTime: TimeInterval = 10 * 60

    private var standSince: Date
    private var waterSince: Date
    private var lastTick: Date

    init(now: Date) {
        standSince = now
        waterSince = now
        lastTick = now
    }

    mutating func restart(_ reminder: Reminder, now: Date) {
        switch reminder {
        case .stand: standSince = now
        case .water: waterSince = now
        }
    }

    mutating func restartAll(now: Date) {
        restart(.stand, now: now)
        restart(.water, now: now)
        lastTick = now
    }

    mutating func snooze(_ reminders: Set<Reminder>, now: Date, config: WellnessConfig) {
        for r in reminders {
            let interval = TimeInterval((r == .stand ? config.standMinutes : config.waterMinutes) * 60)
            restart(r, now: now.addingTimeInterval(Self.snoozeTime - interval))
        }
    }

    static func isAway(idle: TimeInterval) -> Bool { idle >= awayLimit }

    mutating func tick(now: Date, idle: TimeInterval, pomodoroRunning: Bool,
                       goalReached: Bool, config: WellnessConfig) -> Set<Reminder> {
        let gap = now.timeIntervalSince(lastTick)
        lastTick = now
        if Self.isAway(idle: idle) || gap >= Self.awayLimit {
            restartAll(now: now)
            return []
        }
        if pomodoroRunning { standSince = now }

        var due: Set<Reminder> = []
        if config.standMinutes > 0, now.timeIntervalSince(standSince) >= TimeInterval(config.standMinutes * 60) {
            due.insert(.stand)
        }
        if config.waterMinutes > 0, !goalReached,
           now.timeIntervalSince(waterSince) >= TimeInterval(config.waterMinutes * 60) {
            due.insert(.water)
        }
        due.forEach { restart($0, now: now) }
        return due
    }
}
