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
    private var currentHeights: [CGFloat] = [3.2, 3.2, 3.2, 3.2, 3.2, 3.2]

    // Exact iPadOS 6-bar symmetric silhouette from screenshot: short, medium, tall, tall, medium, short
    private let maxPeaks: [CGFloat] = [6.5, 12.5, 18.0, 16.0, 11.5, 6.5]
    private let minFloors: [CGFloat] = [3.5, 5.5, 7.5, 6.8, 5.0, 3.5]
    private let speeds: [Double] = [6.4, 8.2, 5.6, 7.5, 8.8, 6.1]
    private let offsets: [Double] = [0.0, 1.4, 2.8, 0.7, 2.1, 3.5]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        for _ in 0..<6 {
            let layer = CALayer()
            layer.backgroundColor = UIColor.white.withAlphaComponent(0.95).cgColor
            layer.cornerRadius = 1.2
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
        CGSize(width: 26, height: 18)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        positionBars()
    }

    @objc private func tick() {
        let t = CACurrentMediaTime()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<6 {
            let target: CGFloat
            if playing {
                let w1 = sin(t * speeds[i] + offsets[i])
                let w2 = cos(t * (speeds[i] * 0.62) - offsets[i])
                let norm = CGFloat((w1 * 0.6 + w2 * 0.4 + 1.0) * 0.5)
                target = minFloors[i] + (maxPeaks[i] - minFloors[i]) * norm
            } else {
                target = 3.2
            }
            currentHeights[i] += (target - currentHeights[i]) * 0.28
        }
        positionBars()
        CATransaction.commit()
    }

    private func positionBars() {
        let barW: CGFloat = 2.4
        let gap: CGFloat = 2.0
        let totalW = CGFloat(bars.count) * barW + CGFloat(bars.count - 1) * gap
        let startX = (bounds.width - totalW) * 0.5
        let midY = bounds.height * 0.5
        for (i, bar) in bars.enumerated() {
            let h = currentHeights[i]
            let x = startX + CGFloat(i) * (barW + gap)
            bar.frame = CGRect(x: x, y: midY - h * 0.5, width: barW, height: h)
        }
    }
}
