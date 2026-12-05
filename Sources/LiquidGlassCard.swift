import SwiftUI
import UIKit

struct LiquidGlassCard<Content: View>: View {
    var topColor: Color = Color.white.opacity(0.14)
    var bottomColor: Color = Color.white.opacity(0.05)
    var cornerRadius: CGFloat = 34
    let content: () -> Content

    init(
        topColor: Color = Color.white.opacity(0.14),
        bottomColor: Color = Color.white.opacity(0.05),
        cornerRadius: CGFloat = 34,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.topColor = topColor
        self.bottomColor = bottomColor
        self.cornerRadius = cornerRadius
        self.content = content
    }

    var body: some View {
        content()
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [topColor, bottomColor],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.45),
                                Color.white.opacity(0.12),
                                Color.white.opacity(0.25)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
            )
            .shadow(color: Color.black.opacity(0.45), radius: 22, x: 0, y: 12)
    }
}

struct AudioVisualizer: UIViewRepresentable {
    var isPlaying: Bool

    func makeUIView(context: Context) -> NativeWaveformUIView {
        let view = NativeWaveformUIView()
        view.setPlaying(isPlaying)
        return view
    }

    func updateUIView(_ uiView: NativeWaveformUIView, context: Context) {
        uiView.setPlaying(isPlaying)
    }
}

final class NativeWaveformUIView: UIView {
    private var bars: [CALayer] = []
    private var displayLink: CADisplayLink?
    private var playing = false
    private var currentHeights: [CGFloat] = [4, 4, 4, 4]
    private let speeds: [Double] = [5.8, 7.6, 4.9, 6.7]
    private let offsets: [Double] = [0.0, 1.9, 3.6, 1.1]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        for _ in 0..<4 {
            let layer = CALayer()
            layer.backgroundColor = UIColor.white.withAlphaComponent(0.95).cgColor
            layer.cornerRadius = 1.5
            self.layer.addSublayer(layer)
            bars.append(layer)
        }
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFramesPerSecond = 60
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit { displayLink?.invalidate() }

    func setPlaying(_ isPlaying: Bool) {
        playing = isPlaying
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: 22, height: 18)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        positionBars()
    }

    @objc private func tick() {
        let t = CACurrentMediaTime()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<4 {
            let target: CGFloat
            if playing {
                let w1 = sin(t * speeds[i] + offsets[i])
                let w2 = cos(t * (speeds[i] * 0.55) - offsets[i])
                let norm = CGFloat((w1 * 0.65 + w2 * 0.35 + 1.0) * 0.5)
                target = 4.0 + (14.0 * norm)
            } else {
                target = 4.0
            }
            currentHeights[i] += (target - currentHeights[i]) * 0.25
        }
        positionBars()
        CATransaction.commit()
    }

    private func positionBars() {
        let barW: CGFloat = 3.0
        let gap: CGFloat = 2.4
        let totalW = CGFloat(bars.count) * barW + CGFloat(bars.count - 1) * gap
        let startX = (bounds.width - totalW) * 0.5
        let bottomY = bounds.height
        for (i, bar) in bars.enumerated() {
            let h = currentHeights[i]
            let x = startX + CGFloat(i) * (barW + gap)
            bar.frame = CGRect(x: x, y: bottomY - h, width: barW, height: h)
        }
    }
}
