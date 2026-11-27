import Foundation

struct Pomodoro: Equatable {
    enum Phase: Equatable { case work, shortBreak, longBreak }

    static let roundsPerCycle = 4
    private static let awayLimit: TimeInterval = 5 * 60

    private(set) var phase: Phase = .work
    private(set) var rounds = 0
    private(set) var end: Date?
    private var paused: TimeInterval?

    var isRunning: Bool { end != nil }
    var isIdle: Bool { end == nil && paused == nil }

    func duration(_ config: WellnessConfig) -> TimeInterval {
        switch phase {
        case .work: return TimeInterval(config.workMinutes * 60)
        case .shortBreak: return TimeInterval(config.shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(config.longBreakMinutes * 60)
        }
    }

    func remaining(now: Date, config: WellnessConfig) -> TimeInterval {
        if let end { return max(end.timeIntervalSince(now), 0) }
        return paused ?? duration(config)
    }

    mutating func start(now: Date, config: WellnessConfig) {
        end = now.addingTimeInterval(remaining(now: now, config: config))
        paused = nil
    }

    mutating func pause(now: Date) {
        guard let end else { return }
        paused = max(end.timeIntervalSince(now), 0)
        self.end = nil
    }

    mutating func reset() { self = Pomodoro() }

    mutating func skip(now: Date, config: WellnessConfig) {
        let running = isRunning
        nextPhase()
        end = running ? now.addingTimeInterval(duration(config)) : nil
        paused = nil
    }

    mutating func advance(now: Date, config: WellnessConfig) -> Phase? {
        guard let end, now >= end else { return nil }
        let away = now.timeIntervalSince(end) > Self.awayLimit
        nextPhase()
        self.end = away ? nil : now.addingTimeInterval(duration(config))
        return phase
    }

    private mutating func nextPhase() {
        switch phase {
        case .work:
            rounds += 1
            phase = rounds >= Self.roundsPerCycle ? .longBreak : .shortBreak
        case .shortBreak:
            phase = .work
        case .longBreak:
            rounds = 0
            phase = .work
        }
    }
}
