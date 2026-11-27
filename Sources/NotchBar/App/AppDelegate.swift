import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let music = MusicManager()
    private let clipboard = ClipboardManager()
    private let docker = DockerManager()
    private let settings = AppSettings()
    private let notes = NotesStore()
    private let calculator = CalculatorModel()
    private let wellness = WellnessManager()
    private var notches: [(id: CGDirectDisplayID, controller: NotchController)] = []
    private let activity = ActivityMonitor()
    private var statusItem: NSStatusItem?

    func applicationWillTerminate(_ notification: Notification) {
        clipboard.clear()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        clipboard.onNewItem = { [weak self] item in
            self?.notches.forEach { $0.controller.vm.showPeek(item) }
        }
        wellness.onAlert = { [weak self] alert in
            guard let self, self.activity.state.isActive else { return }
            self.notches.forEach { $0.controller.vm.showAlert(alert) }
        }
        syncNotches(rebuild: true)
        settings.onChange = { [weak self] in self?.applySettings() }
        applySettings()
        setupStatusItem()
        activity.onChange = { [weak self] active in self?.setActive(active) }
        activity.start()

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    private func applySettings() {
        if settings.musicEnabled { music.start() } else { music.stop() }
        if settings.clipboardEnabled { clipboard.start() } else { clipboard.stop() }
        if settings.wellnessEnabled { wellness.start() } else { wellness.stop() }
        updateWatchers()
        notches.forEach { $0.controller.vm.ensureValidTab(settings) }
        DispatchQueue.main.async { [weak self] in self?.syncNotches(rebuild: false) }
    }

    private func updateWatchers() {
        let open = notches.map(\.controller.vm).filter(\.isExpanded)
        docker.setWatching(settings.dockerEnabled && open.contains { $0.tab == .docker })
        music.setLiveUpdates(settings.musicEnabled && open.contains { $0.tab == .music })
    }

    private func setActive(_ active: Bool) {
        notches.forEach { $0.controller.setSuspended(!active) }
        if active { clipboard.resume() } else { clipboard.suspend() }
        wellness.setUserPresent(active)
        updateWatchers()
    }

    static func screensToShow(hasNotch: [Bool], extended: Bool) -> [Int] {
        guard !hasNotch.isEmpty else { return [] }
        if extended { return Array(hasNotch.indices) }
        return [hasNotch.firstIndex(of: true) ?? 0]
    }

    private static func displayID(_ screen: NSScreen) -> CGDirectDisplayID {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    private func syncNotches(rebuild: Bool) {
        if rebuild {
            notches.forEach { $0.controller.tearDown() }
            notches = []
        }
        let screens = NSScreen.screens
        let hasNotch = screens.map { NotchController.geometry(for: $0).style == .notch }
        let wanted = Self.screensToShow(hasNotch: hasNotch, extended: settings.extendedEnabled).map { screens[$0] }
        let wantedIDs = Set(wanted.map(Self.displayID))
        notches.removeAll { entry in
            guard !wantedIDs.contains(entry.id) else { return false }
            entry.controller.tearDown()
            return true
        }
        for screen in wanted where !notches.contains(where: { $0.id == Self.displayID(screen) }) {
            let n = NotchController(screen: screen, music: music, clipboard: clipboard, docker: docker,
                                    notes: notes, calculator: calculator,
                                    wellness: wellness, settings: settings)
            n.vm.onStateChange = { [weak self] in self?.updateWatchers() }
            if !activity.state.isActive { n.setSuspended(true) }
            n.vm.ensureValidTab(settings)
            notches.append((Self.displayID(screen), n))
        }
        updateWatchers()
    }

    @objc private func screensChanged() {
        syncNotches(rebuild: true)
    }


    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "rectangle.topthird.inset.filled",
                                     accessibilityDescription: "NotchBar")
            ?? NSImage(systemSymbolName: "music.note", accessibilityDescription: "NotchBar")

        let menu = NSMenu()
        let login = NSMenuItem(title: "Abrir al iniciar sesión", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Salir de NotchBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
        item.menu = menu
        statusItem = item
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("NotchBar: no se pudo cambiar inicio de sesión: \(error)")
        }
        sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
}
