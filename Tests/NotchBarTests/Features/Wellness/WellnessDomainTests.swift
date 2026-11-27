import Testing
import Foundation
@testable import NotchBar

private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
private func at(_ minutes: Double) -> Date { t0.addingTimeInterval(minutes * 60) }

struct PomodoroTests {
    let config = WellnessConfig()

    @Test func workEndsInShortBreakAndFourthInLong() {
        var p = Pomodoro()
        p.start(now: t0, config: config)
        #expect(p.remaining(now: at(10), config: config) == 15 * 60)
        #expect(p.advance(now: at(24), config: config) == nil)
        #expect(p.advance(now: at(25), config: config) == .shortBreak)
        #expect(p.isRunning)
        #expect(p.advance(now: at(30), config: config) == .work)
        for _ in 0..<2 { p.skip(now: at(31), config: config); p.skip(now: at(31), config: config) }
        p.skip(now: at(32), config: config)
        #expect(p.phase == .longBreak)
        #expect(p.rounds == 4)
        p.skip(now: at(33), config: config)
        #expect(p.phase == .work)
        #expect(p.rounds == 0)
    }

    @Test func pauseKeepsRemainingAndResetClears() {
        var p = Pomodoro()
        p.start(now: t0, config: config)
        p.pause(now: at(5))
        #expect(!p.isRunning)
        #expect(p.remaining(now: at(50), config: config) == 20 * 60)
        p.start(now: at(60), config: config)
        #expect(p.end == at(80))
        p.reset()
        #expect(p == Pomodoro())
    }

    @Test func longAbsenceStopsInsteadOfChaining() {
        var p = Pomodoro()
        p.start(now: t0, config: config)
        #expect(p.advance(now: at(90), config: config) == .shortBreak)
        #expect(!p.isRunning)
    }
}

struct WaterLogTests {
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    @Test func countsPerDayAndNeverNegative() {
        var log = WaterLog()
        log.add(-1, on: t0, goal: 8, calendar: calendar)
        #expect(log.glasses(on: t0, calendar: calendar) == 0)
        log.add(1, on: t0, goal: 8, calendar: calendar)
        log.add(1, on: t0, goal: 8, calendar: calendar)
        #expect(log.glasses(on: t0, calendar: calendar) == 2)
        #expect(log.glasses(on: at(24 * 60), calendar: calendar) == 0)
    }

    @Test func weekEndsTodayAndKeepsEachDaysGoal() {
        var log = WaterLog()
        for _ in 0..<2 { log.add(1, on: at(-24 * 60), goal: 2, calendar: calendar) }
        let week = log.week(endingOn: t0, goal: 8, calendar: calendar)
        #expect(week.count == 7)
        #expect(week[5].completed)
        #expect(!week[6].completed)
        #expect(week[6].goal == 8)
    }
}

struct ReminderEngineTests {
    let config = WellnessConfig()

    private func run(_ e: inout ReminderEngine, from: Int, to: Int, pomodoro: Bool = false) -> [(Int, Set<Reminder>)] {
        var fired: [(Int, Set<Reminder>)] = []
        for m in from...to {
            let due = e.tick(now: at(Double(m)), idle: 0, pomodoroRunning: pomodoro, goalReached: false, config: config)
            if !due.isEmpty { fired.append((m, due)) }
        }
        return fired
    }

    @Test func standsAt30AndGroupsWithWaterAt60() {
        var e = ReminderEngine(now: t0)
        let fired = run(&e, from: 1, to: 60)
        #expect(fired.map(\.0) == [30, 60])
        #expect(fired[0].1 == [.stand])
        #expect(fired[1].1 == [.stand, .water])
    }

    @Test func pomodoroReplacesStandReminder() {
        var e = ReminderEngine(now: t0)
        #expect(run(&e, from: 1, to: 59, pomodoro: true).isEmpty)
    }

    @Test func idleFiveMinutesRestartsCounters() {
        var e = ReminderEngine(now: t0)
        _ = run(&e, from: 1, to: 20)
        #expect(e.tick(now: at(21), idle: 300, pomodoroRunning: false, goalReached: false, config: config).isEmpty)
        #expect(run(&e, from: 22, to: 60).first?.0 == 51)
    }

    @Test func gapWithoutTicksCountsAsAway() {
        var e = ReminderEngine(now: t0)
        _ = run(&e, from: 1, to: 20)
        #expect(run(&e, from: 120, to: 160).first?.0 == 150)
    }

    @Test func snoozeRefiresInTenMinutes() {
        var e = ReminderEngine(now: t0)
        _ = run(&e, from: 1, to: 30)
        e.snooze([.stand], now: at(30), config: config)
        #expect(run(&e, from: 31, to: 45).first?.0 == 40)
    }

    @Test func disabledAndCompletedStayQuiet() {
        var off = config
        off.standMinutes = 0
        var e = ReminderEngine(now: t0)
        for m in 1...90 {
            #expect(e.tick(now: at(Double(m)), idle: 0, pomodoroRunning: false, goalReached: true, config: off).isEmpty)
        }
    }
}

struct PixelBottleTests {
    @Test func waterRisesWithProgress() {
        func water(_ f: Double) -> Int { PixelSprites.bottle(fill: f).joined().filter { $0 == "a" || $0 == "w" }.count }
        #expect(water(0) == 0)
        #expect(water(0.5) > 0)
        #expect(water(1) > water(0.5))
        #expect(water(2) == water(1))
    }

    @Test func spritesAreRectangular() {
        for s in [PixelSprites.tomato, PixelSprites.stretchUp, PixelSprites.stretchSide, PixelSprites.bottle(fill: 1)] {
            #expect(Set(s.map(\.count)).count == 1)
        }
    }
}
