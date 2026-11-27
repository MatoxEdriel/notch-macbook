import AppKit
import SwiftUI
import Combine

@MainActor
final class NotchController {
    let vm: NotchViewModel
    private let panel = NotchPanel()
    private let sensor = HoverSensorPanel()
    private var vmObserver: AnyCancellable?
    private var monitors: [Any] = []
    private var collapseWork: DispatchWorkItem?

    init(screen: NSScreen, music: MusicManager, clipboard: ClipboardManager, docker: DockerManager,
         notes: NotesStore, calculator: CalculatorModel, wellness: WellnessManager, settings: AppSettings) {
        let g = Self.geometry(for: screen)
        vm = NotchViewModel(music: music, style: g.style, notchSize: g.size, screenFrame: screen.frame, topInset: g.topInset)

        let host = FirstMouseHostingView(rootView: NotchView(vm: vm, music: music, clipboard: clipboard, docker: docker,
                                                      notes: notes, calculator: calculator,
                                                      wellness: wellness, settings: settings))
        host.sizingOptions = []
        panel.contentView = host

        sensor.onEnter = { [weak self] in
            MainActor.assumeIsolated { self?.sensorEntered() }
        }

        layout(on: screen)
        sensor.orderFrontRegardless()
        panel.orderFrontRegardless()
        updateSensor()
        vmObserver = vm.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateSensor() }
        }
    }

    private func updateSensor() {
        guard !vm.isExpanded else { return }
        let r = vm.hitRect(padding: 4)
        if sensor.frame != r { sensor.setFrame(r, display: false) }
    }

    private func sensorEntered() {
        installMouseMonitors()
        handleMouse()
    }

    func setSuspended(_ suspended: Bool) {
        if suspended {
            collapse()
            sensor.orderOut(nil)
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
            sensor.orderFrontRegardless()
            updateSensor()
        }
    }

    func tearDown() {
        collapseWork?.cancel()
        removeMouseMonitors()
        vmObserver = nil
        sensor.orderOut(nil)
        panel.orderOut(nil)
    }

    private func layout(on screen: NSScreen) {
        let w = vm.expandedSize.width + 120
        let h = vm.expandedSize.height + 60 + vm.topInset
        let frame = NSRect(x: screen.frame.midX - w / 2, y: screen.frame.maxY - h, width: w, height: h)
        panel.setFrame(frame, display: true)
    }

    static func style(safeTop: CGFloat, hasAuxAreas: Bool) -> NotchViewModel.Style {
        safeTop > 0 && hasAuxAreas ? .notch : .island
    }

    static func geometry(for screen: NSScreen) -> (style: NotchViewModel.Style, size: CGSize, topInset: CGFloat) {
        let left = screen.auxiliaryTopLeftArea
        let right = screen.auxiliaryTopRightArea
        if style(safeTop: screen.safeAreaInsets.top, hasAuxAreas: left != nil && right != nil) == .notch,
           let left, let right {
            let width = screen.frame.width - left.width - right.width
            return (.notch, CGSize(width: width, height: screen.safeAreaInsets.top), 0)
        }
        let menuBar = max(screen.frame.maxY - screen.visibleFrame.maxY, 0)
        return (.island, NotchViewModel.islandIdleSize, menuBar + 8)
    }


    private func installMouseMonitors() {
        guard monitors.isEmpty else { return }
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .leftMouseUp]
        if let g = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.handleMouse() }
        }) { monitors.append(g) }
        if let l = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handleMouse() }
            return event
        }) { monitors.append(l) }
    }

    private func removeMouseMonitors() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
    }

    private func collapse() {
        if panel.isKeyWindow {
            _ = panel.makeFirstResponder(nil)
            panel.orderOut(nil)
            panel.orderFrontRegardless()
        }
        vm.isExpanded = false
        panel.ignoresMouseEvents = true
        removeMouseMonitors()
        updateSensor()
    }

    private static var mouseHeld: Bool { NSEvent.pressedMouseButtons & 1 != 0 }

    private func handleMouse() {
        let p = NSEvent.mouseLocation
        let inside = vm.hitRect(padding: vm.isExpanded ? 10 : 4).contains(p)

        if inside {
            collapseWork?.cancel()
            collapseWork = nil
            if !vm.isExpanded {
                if let peek = vm.peek { vm.tab = peek.tab; vm.peek = nil }
                vm.isExpanded = true
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        } else if !vm.isExpanded {
            removeMouseMonitors()
        } else if collapseWork == nil && !Self.mouseHeld {
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.collapseWork = nil
                if !Self.mouseHeld && !self.vm.hitRect(padding: 10).contains(NSEvent.mouseLocation) {
                    self.collapse()
                }
            }
            collapseWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
        }
        let ignore = !(vm.isExpanded && inside)
        if panel.ignoresMouseEvents != ignore { panel.ignoresMouseEvents = ignore }
    }
}
