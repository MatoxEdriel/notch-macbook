import Testing
import Foundation
@testable import NotchBar

@MainActor
struct ScreenSelectionTests {
    @Test func notchScreenIsPrimaryAndExtendedShowsAll() {
        let shown = AppDelegate.screensToShow(hasNotch: [false, true, false], extended: true)
        #expect(shown == [0, 1, 2])
    }

    @Test func extendedOffKeepsOnlyNotchScreen() {
        #expect(AppDelegate.screensToShow(hasNotch: [false, true], extended: false) == [1])
    }

    @Test func withoutNotchFirstScreenIsPrimary() {
        #expect(AppDelegate.screensToShow(hasNotch: [false, false], extended: false) == [0])
    }

    @Test func noScreensShowsNothing() {
        #expect(AppDelegate.screensToShow(hasNotch: [], extended: false).isEmpty)
    }

    @Test func extendedSettingDefaultsOnAndPersists() {
        let defaults = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        let settings = AppSettings(defaults: defaults)
        #expect(settings.extendedEnabled)
        settings.extendedEnabled = false
        #expect(AppSettings(defaults: defaults).extendedEnabled == false)
    }
}
