import AppKit
import Combine

@MainActor
final class NotchViewModel: ObservableObject {
    enum Tab: CaseIterable { case music, clipboard, docker, notes, calculator, wellness, settings }
    enum Style: Equatable { case notch, island }

    @Published var isExpanded = false { didSet { if isExpanded != oldValue { onStateChange?() } } }
    @Published var tab: Tab = .music { didSet { if tab != oldValue { onStateChange?() } } }
    var onStateChange: (() -> Void)?
    enum Peek {
        case clip(ClipItem)
        case wellness(WellnessAlert)

        var id: UUID {
            switch self {
            case .clip(let item): return item.id
            case .wellness(let alert): return alert.id
            }
        }

        var tab: Tab {
            switch self {
            case .clip: return .clipboard
            case .wellness: return .wellness
            }
        }
    }

    @Published var peek: Peek?
    private var peekWork: DispatchWorkItem?
    let style: Style
    let notchSize: CGSize
    let screenFrame: CGRect
    let topInset: CGFloat

    static let headerPadding: CGFloat = 14
    static let cameraGap: CGFloat = 8
    private static let minSideWidth: CGFloat = 186
    static let islandIdleSize = CGSize(width: 120, height: 30)

    var isIsland: Bool { style == .island }

    private var cameraWidth: CGFloat { isIsland ? 0 : notchSize.width }
    private var cameraGap: CGFloat { isIsland ? 0 : Self.cameraGap }

    var expandedSize: CGSize {
        let needed = cameraWidth + 2 * (Self.minSideWidth + cameraGap + Self.headerPadding)
        return CGSize(width: max(520, needed), height: 182)
    }

    var headerSideWidth: CGFloat {
        max((expandedSize.width - 2 * Self.headerPadding - cameraWidth) / 2 - cameraGap, 0)
    }
    let music: MusicManager
    private var cancellable: AnyCancellable?

    init(music: MusicManager, style: Style, notchSize: CGSize, screenFrame: CGRect, topInset: CGFloat) {
        self.music = music
        self.style = style
        self.notchSize = notchSize
        self.screenFrame = screenFrame
        self.topInset = topInset
        cancellable = music.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
    }

    var showsLiveActivity: Bool { music.hasTrack && music.isPlaying }

    var contentSize: CGSize {
        if isExpanded { return expandedSize }
        if isIsland {
            if peek != nil { return CGSize(width: 300, height: 58) }
            if showsLiveActivity { return CGSize(width: 280, height: notchSize.height + 4) }
            return notchSize
        }
        if peek != nil { return CGSize(width: notchSize.width + 190, height: notchSize.height + 56) }
        if showsLiveActivity { return CGSize(width: notchSize.width + 84, height: notchSize.height) }
        return notchSize
    }

    func ensureValidTab(_ settings: AppSettings) {
        guard !settings.isEnabled(tab) else { return }
        tab = Tab.allCases.first(where: settings.isEnabled) ?? .settings
    }

    func showPeek(_ item: ClipItem) {
        if case .wellness = peek { return }
        present(.clip(item), for: 2.5)
    }

    func showAlert(_ alert: WellnessAlert) {
        present(.wellness(alert), for: 10)
    }

    private func present(_ content: Peek, for seconds: TimeInterval) {
        guard !isExpanded else { return }
        peek = content
        peekWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.peek = nil }
        peekWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: w)
    }

    var topRadius: CGFloat { isIsland ? 0 : (isExpanded || peek != nil ? 14 : 6) }

    var islandRadius: CGFloat {
        if isExpanded { return 28 }
        if peek != nil { return 22 }
        return contentSize.height / 2
    }
    var bottomRadius: CGFloat { isExpanded ? 32 : (peek != nil ? 22 : 12) }

    var shapeSize: CGSize {
        CGSize(width: contentSize.width + topRadius * 2, height: contentSize.height)
    }

    func hitRect(padding: CGFloat) -> CGRect {
        let s = shapeSize
        return CGRect(x: screenFrame.midX - s.width / 2 - padding,
                      y: screenFrame.maxY - topInset - s.height - padding,
                      width: s.width + padding * 2,
                      height: s.height + padding + (isIsland ? padding : 4))
    }
}
