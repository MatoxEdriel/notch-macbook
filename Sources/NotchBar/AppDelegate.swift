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
    private var notches: [NotchController] = []
    private var statusItem: NSStatusItem?

    func applicationWillTerminate(_ notification: Notification) {
        clipboard.clear()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        clipboard.onNewItem = { [weak self] item in
            self?.notches.forEach { $0.vm.showPeek(item) }
        }
        buildNotches()
        settings.onChange = { [weak self] in self?.applySettings() }
        applySettings()
        setupStatusItem()

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    private func applySettings() {
        if settings.musicEnabled { music.start() } else { music.stop() }
        if settings.clipboardEnabled { clipboard.start() } else { clipboard.stop() }
        updateDockerWatching()
        notches.forEach { $0.vm.ensureValidTab(settings) }
    }

    private func updateDockerWatching() {
        docker.setWatching(settings.dockerEnabled && notches.contains { $0.vm.isExpanded })
    }

    private func buildNotches() {
        notches.forEach { $0.tearDown() }
        notches = NSScreen.screens.map { screen in
            let n = NotchController(screen: screen, music: music, clipboard: clipboard, docker: docker,
                                    notes: notes, calculator: calculator, settings: settings)
            n.vm.onExpandedChange = { [weak self] _ in self?.updateDockerWatching() }
            n.vm.ensureValidTab(settings)
            return n
        }
        updateDockerWatching()
    }

    @objc private func screensChanged() {
        buildNotches()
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
