import SwiftUI

struct Visualizer: View {
    let isPlaying: Bool
    let color: Color
    let height: CGFloat

    var body: some View {
        VisualizerLayerView(isPlaying: isPlaying, color: color)
            .frame(width: VisualizerNSView.totalWidth, height: height)
    }
}

struct VisualizerLayerView: NSViewRepresentable {
    let isPlaying: Bool
    let color: Color

    func makeNSView(context: Context) -> VisualizerNSView { VisualizerNSView(frame: .zero) }

    func updateNSView(_ view: VisualizerNSView, context: Context) {
        view.color = NSColor(color)
        view.isPlaying = isPlaying
    }
}

final class VisualizerNSView: NSView {
    static let barCount = 4
    static let barWidth: CGFloat = 3
    static let spacing: CGFloat = 2
    static var totalWidth: CGFloat { CGFloat(barCount) * barWidth + CGFloat(barCount - 1) * spacing }

    private static let durations: [CFTimeInterval] = [0.42, 0.31, 0.53, 0.37]
    private static let restScale: CGFloat = 0.25
    private var bars: [CALayer] = []

    var color: NSColor = .white {
        didSet {
            guard color != oldValue else { return }
            bars.forEach { $0.backgroundColor = color.cgColor }
        }
    }

    var isPlaying = false {
        didSet { if isPlaying != oldValue { updateAnimations() } }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for _ in 0..<Self.barCount {
            let bar = CALayer()
            bar.backgroundColor = color.cgColor
            bar.cornerRadius = Self.barWidth / 2
            bar.transform = CATransform3DMakeScale(1, Self.restScale, 1)
            layer?.addSublayer(bar)
            bars.append(bar)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) no soportado") }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let x0 = (bounds.width - Self.totalWidth) / 2
        for (i, bar) in bars.enumerated() {
            bar.bounds = CGRect(x: 0, y: 0, width: Self.barWidth, height: bounds.height)
            bar.position = CGPoint(x: x0 + CGFloat(i) * (Self.barWidth + Self.spacing) + Self.barWidth / 2,
                                   y: bounds.midY)
        }
        CATransaction.commit()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateAnimations()
    }

    private func updateAnimations() {
        let now = CACurrentMediaTime()
        for (i, bar) in bars.enumerated() {
            bar.removeAnimation(forKey: "pulse")
            guard isPlaying, window != nil else { continue }
            let a = CABasicAnimation(keyPath: "transform.scale.y")
            a.fromValue = Self.restScale
            a.toValue = 1.0
            a.duration = Self.durations[i % Self.durations.count]
            a.autoreverses = true
            a.repeatCount = .infinity
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            a.beginTime = now - Double(i) * 0.13
            bar.add(a, forKey: "pulse")
        }
    }
}
