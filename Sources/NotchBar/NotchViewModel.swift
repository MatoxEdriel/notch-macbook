import AppKit
import Combine

@MainActor
final class NotchViewModel: ObservableObject {
    enum Tab: CaseIterable { case music, clipboard, docker, notes, calculator, settings }

    @Published var isExpanded = false { didSet { if isExpanded != oldValue { onExpandedChange?(isExpanded) } } }
    var onExpandedChange: ((Bool) -> Void)?
    @Published var tab: Tab = .music
    @Published var peek: ClipItem?
    private var peekWork: DispatchWorkItem?
    @Published var notchSize: CGSize
    @Published var screenFrame: CGRect

    static let headerPadding: CGFloat = 14
    static let cameraGap: CGFloat = 8
    private static let minSideWidth: CGFloat = 186

    var expandedSize: CGSize {
        let needed = notchSize.width + 2 * (Self.minSideWidth + Self.cameraGap + Self.headerPadding)
        return CGSize(width: max(520, needed), height: 182)
    }

    var headerSideWidth: CGFloat {
        max((expandedSize.width - 2 * Self.headerPadding - notchSize.width) / 2 - Self.cameraGap, 0)
    }
    let music: MusicManager
    private var cancellable: AnyCancellable?

    init(music: MusicManager, notchSize: CGSize, screenFrame: CGRect) {
        self.music = music
        self.notchSize = notchSize
        self.screenFrame = screenFrame
        cancellable = music.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
    }

    var showsLiveActivity: Bool { music.hasTrack && music.isPlaying }

    var contentSize: CGSize {
        if isExpanded { return expandedSize }
        if peek != nil { return CGSize(width: notchSize.width + 190, height: notchSize.height + 56) }
        if showsLiveActivity { return CGSize(width: notchSize.width + 84, height: notchSize.height) }
        return notchSize
    }

    func ensureValidTab(_ settings: AppSettings) {
        guard !settings.isEnabled(tab) else { return }
        tab = Tab.allCases.first(where: settings.isEnabled) ?? .settings
    }

    func showPeek(_ item: ClipItem) {
        guard !isExpanded else { return }
        peek = item
        peekWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.peek = nil }
        peekWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: w)
    }

    var topRadius: CGFloat { isExpanded || peek != nil ? 14 : 6 }
    var bottomRadius: CGFloat { isExpanded ? 32 : (peek != nil ? 22 : 12) }

    var shapeSize: CGSize {
        CGSize(width: contentSize.width + topRadius * 2, height: contentSize.height)
    }

    func hitRect(padding: CGFloat) -> CGRect {
        let s = shapeSize
        return CGRect(x: screenFrame.midX - s.width / 2 - padding,
                      y: screenFrame.maxY - s.height - padding,
                      width: s.width + padding * 2,
                      height: s.height + padding + 4)
    }
}
