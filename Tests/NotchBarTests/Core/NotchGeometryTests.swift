import Testing
import AppKit
@testable import NotchBar

@MainActor
struct NotchGeometryTests {
    let screen = CGRect(x: 0, y: 0, width: 1470, height: 956)
    let external = CGRect(x: 1470, y: 0, width: 2560, height: 1440)

    func notchVM() -> NotchViewModel {
        NotchViewModel(music: MusicManager(), style: .notch, notchSize: CGSize(width: 179, height: 32),
                       screenFrame: screen, topInset: 0)
    }

    func islandVM() -> NotchViewModel {
        NotchViewModel(music: MusicManager(), style: .island, notchSize: NotchViewModel.islandIdleSize,
                       screenFrame: external, topInset: 33)
    }

    @Test func notchKeepsCameraGapInHeader() {
        let vm = notchVM()
        #expect(vm.expandedSize.width == 595)
        #expect(vm.headerSideWidth == 186)
        #expect(vm.topRadius > 0)
    }

    @Test func islandHasNoCameraGapAndDefaultWidth() {
        let vm = islandVM()
        #expect(vm.expandedSize.width == 520)
        #expect(vm.headerSideWidth == 246)
        #expect(vm.topRadius == 0)
    }

    @Test func islandFloatsBelowMenuBar() {
        let vm = islandVM()
        let r = vm.hitRect(padding: 0)
        #expect(r.maxY == external.maxY - 33)
        #expect(r.midX == external.midX)
        #expect(r.width == NotchViewModel.islandIdleSize.width)
    }

    @Test func notchHitRectTouchesTopEdge() {
        let vm = notchVM()
        let r = vm.hitRect(padding: 0)
        #expect(r.maxY >= screen.maxY)
    }

    @Test func islandIsPillShapedWhenCollapsedAndRoundedWhenOpen() {
        let vm = islandVM()
        #expect(vm.islandRadius == NotchViewModel.islandIdleSize.height / 2)
        vm.isExpanded = true
        #expect(vm.islandRadius == 28)
    }

    @Test func styleDetection() {
        #expect(NotchController.style(safeTop: 32, hasAuxAreas: true) == .notch)
        #expect(NotchController.style(safeTop: 0, hasAuxAreas: false) == .island)
        #expect(NotchController.style(safeTop: 32, hasAuxAreas: false) == .island)
    }
}
