import Testing
@testable import NotchBar

struct ActivityStateTests {
    @Test func activeOnlyWhenAwakeUnlockedAndInSession() {
        var s = ActivityState()
        #expect(s.isActive)
        s.screensAsleep = true
        #expect(!s.isActive)
        s.screensAsleep = false
        s.locked = true
        #expect(!s.isActive)
        s.locked = false
        s.sessionInactive = true
        #expect(!s.isActive)
    }
}
