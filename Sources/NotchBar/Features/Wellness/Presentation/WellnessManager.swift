import AppKit
import SwiftUI

struct WellnessAlert: Equatable {
    enum Kind: Equatable { case reminders(Set<Reminder>), pomodoro(Pomodoro.Phase) }
    let id = UUID()
    let kind: Kind

    var title: String {
        switch kind {
        case .reminders(let r):
            if r.count > 1 { return "Pausa: estírate y toma agua" }
            return r.contains(.stand) ? "Levántate y estírate" : "Toma agua"
        case .pomodoro(let phase):
            return phase == .work ? "A trabajar" : "Hora de descansar"
        }
    }

    var detail: String {
        switch kind {
        case .reminders(let r):
            return r.contains(.stand) ? "Camina 5 minutos" : "Anota tu vaso en NotchBar"
        case .pomodoro(let phase):
            return phase == .work ? "Empieza otra ronda" : "Levántate y muévete un rato"
        }
    }
}

@MainActor
final class WellnessManager: ObservableObject {
    @Published private(set) var data: WellnessData
    @Published private(set) var pomodoro = Pomodoro()
    @Published private(set) var pending: Set<Reminder> = []
    @Published var showsOptions = false

    var onAlert: ((WellnessAlert) -> Void)?

    private let repository: WellnessRepository
    private let now: () -> Date
    private let idle: () -> TimeInterval
    private var engine: ReminderEngine
    private var timer: Timer?
    private var running = false
    private var awaySince: Date?

    init(repository: WellnessRepository = FileWellnessRepository(),
         now: @escaping () -> Date = Date.init,
         idle: @escaping () -> TimeInterval = WellnessManager.systemIdle) {
        self.repository = repository
        self.now = now
        self.idle = idle
        data = repository.load()
        engine = ReminderEngine(now: now())
    }

    nonisolated static func systemIdle() -> TimeInterval {
        guard let any = CGEventType(rawValue: UInt32.max) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }

    var config: WellnessConfig { data.config }
    var glasses: Int { data.water.glasses(on: now()) }
    var week: [WaterDay] { data.water.week(endingOn: now(), goal: config.goalGlasses) }

    func start() {
        guard !running else { return }
        running = true
        engine.restartAll(now: now())
        schedule()
    }

    func stop() {
        guard running else { return }
        running = false
        timer?.invalidate()
        timer = nil
        pomodoro.reset()
        pending = []
    }

    func setUserPresent(_ present: Bool) {
        guard present else {
            if awaySince == nil { awaySince = now() }
            return
        }
        if let since = awaySince, ReminderEngine.isAway(idle: now().timeIntervalSince(since)) {
            engine.restartAll(now: now())
            pending.remove(.stand)
        }
        awaySince = nil
        if running { tick() }
    }

    func tick() {
        let date = now()
        if let phase = pomodoro.advance(now: date, config: config) {
            onAlert?(WellnessAlert(kind: .pomodoro(phase)))
        }
        if awaySince == nil {
            let idleTime = idle()
            if ReminderEngine.isAway(idle: idleTime) { pending.remove(.stand) }
            let due = engine.tick(now: date, idle: idleTime, pomodoroRunning: pomodoro.isRunning,
                                  goalReached: glasses >= config.goalGlasses, config: config)
            if !due.isEmpty {
                pending.formUnion(due)
                onAlert?(WellnessAlert(kind: .reminders(due)))
            }
        }
        schedule()
    }

    private func schedule() {
        timer?.invalidate()
        guard running else { return }
        var wait: TimeInterval = 30
        if let end = pomodoro.end { wait = min(wait, max(end.timeIntervalSince(now()), 0.2)) }
        let next = Timer(timeInterval: wait, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        next.tolerance = wait > 5 ? 5 : 0.1
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    func addGlass(_ amount: Int = 1) {
        data.water.add(amount, on: now(), goal: config.goalGlasses)
        if amount > 0 {
            engine.restart(.water, now: now())
            pending.remove(.water)
        }
        save()
    }

    func completePending() {
        if pending.contains(.water) { addGlass() }
        if pending.contains(.stand) { engine.restart(.stand, now: now()) }
        pending = []
    }

    func snoozePending() {
        engine.snooze(pending, now: now(), config: config)
        pending = []
    }

    func toggle() {
        if pomodoro.isRunning {
            pomodoro.pause(now: now())
        } else {
            pomodoro.start(now: now(), config: config)
            pending.remove(.stand)
        }
        schedule()
    }

    func skip() {
        pomodoro.skip(now: now(), config: config)
        schedule()
    }

    func reset() {
        pomodoro.reset()
        engine.restart(.stand, now: now())
        schedule()
    }

    func update(_ change: (inout WellnessConfig) -> Void) {
        change(&data.config)
        if config.standMinutes == 0 { pending.remove(.stand) }
        if config.waterMinutes == 0 { pending.remove(.water) }
        save()
    }

    func previewAlert() {
        pending = [.stand, .water]
        onAlert?(WellnessAlert(kind: .reminders(pending)))
    }

    private func save() {
        repository.save(data)
    }
}
