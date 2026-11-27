import Testing
import Foundation
@testable import NotchBar

private final class InMemoryWellnessRepository: WellnessRepository, @unchecked Sendable {
    var saved = WellnessData()
    func load() -> WellnessData { saved }
    func save(_ data: WellnessData) { saved = data }
}

private final class Clock: @unchecked Sendable {
    var date = Date(timeIntervalSince1970: 1_800_000_000)
    func advance(minutes: Double) { date += minutes * 60 }
}

@MainActor
struct WellnessManagerTests {
    private let repo = InMemoryWellnessRepository()
    private let clock = Clock()

    private func make() -> (WellnessManager, () -> [WellnessAlert]) {
        let clock = clock
        let manager = WellnessManager(repository: repo, now: { clock.date }, idle: { 0 })
        final class Box { var alerts: [WellnessAlert] = [] }
        let box = Box()
        manager.onAlert = { box.alerts.append($0) }
        manager.start()
        return (manager, { box.alerts })
    }

    private func minutes(_ n: Int, _ manager: WellnessManager) {
        for _ in 0..<n { clock.advance(minutes: 1); manager.tick() }
    }

    @Test func addingGlassesPersists() {
        let (manager, _) = make()
        manager.addGlass()
        manager.addGlass()
        manager.addGlass(-1)
        #expect(manager.glasses == 1)
        #expect(repo.saved.water.glasses(on: clock.date) == 1)
        manager.stop()
    }

    @Test func doneAfterReminderCountsTheGlass() {
        let (manager, alerts) = make()
        minutes(60, manager)
        #expect(manager.pending == [.stand, .water])
        #expect(alerts().count == 2)
        manager.completePending()
        #expect(manager.pending.isEmpty)
        #expect(manager.glasses == 1)
        manager.stop()
    }

    @Test func lockedLongEnoughCountsAsBreak() {
        let (manager, alerts) = make()
        minutes(25, manager)
        manager.setUserPresent(false)
        clock.advance(minutes: 6)
        manager.setUserPresent(true)
        minutes(10, manager)
        #expect(alerts().isEmpty)
        manager.stop()
    }

    @Test func pomodoroAnnouncesPhaseChange() {
        let (manager, alerts) = make()
        manager.toggle()
        minutes(25, manager)
        #expect(alerts().map(\.kind) == [.pomodoro(.shortBreak)])
        manager.stop()
    }
}
