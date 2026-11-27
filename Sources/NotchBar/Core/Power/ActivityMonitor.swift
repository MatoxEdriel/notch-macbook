import AppKit

struct ActivityState: Equatable {
    var screensAsleep = false
    var locked = false
    var sessionInactive = false

    var isActive: Bool { !screensAsleep && !locked && !sessionInactive }
}

@MainActor
final class ActivityMonitor {
    private(set) var state = ActivityState()
    var onChange: ((Bool) -> Void)?

    func start() {
        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(screensSlept), name: NSWorkspace.screensDidSleepNotification, object: nil)
        wnc.addObserver(self, selector: #selector(screensWoke), name: NSWorkspace.screensDidWakeNotification, object: nil)
        wnc.addObserver(self, selector: #selector(sessionResigned), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        wnc.addObserver(self, selector: #selector(sessionActivated), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(self, selector: #selector(screenLocked), name: .init("com.apple.screenIsLocked"), object: nil)
        dnc.addObserver(self, selector: #selector(screenUnlocked), name: .init("com.apple.screenIsUnlocked"), object: nil)
    }

    @objc private func screensSlept() { update { $0.screensAsleep = true } }
    @objc private func screensWoke() { update { $0.screensAsleep = false } }
    @objc private func sessionResigned() { update { $0.sessionInactive = true } }
    @objc private func sessionActivated() { update { $0.sessionInactive = false } }
    @objc private func screenLocked() { update { $0.locked = true } }
    @objc private func screenUnlocked() { update { $0.locked = false } }

    private func update(_ change: (inout ActivityState) -> Void) {
        let wasActive = state.isActive
        change(&state)
        if state.isActive != wasActive { onChange?(state.isActive) }
    }
}
