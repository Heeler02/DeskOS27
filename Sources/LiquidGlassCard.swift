import SwiftUI
import UIKit
import AVFoundation
import Accelerate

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
    private var bandLevels: [CGFloat] = [0, 0, 0, 0, 0, 0]

    private let maxPeaks: [CGFloat] = [6.5, 12.5, 18.0, 16.0, 11.5, 6.5]
    private let minFloors: [CGFloat] = [3.2, 4.0, 4.5, 4.2, 3.8, 3.2]
    private let engine = AVAudioEngine()
    private var tapReady = false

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
        setupAudioMeter()
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFramesPerSecond = 60
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        displayLink?.invalidate()
        if tapReady { engine.inputNode.removeTap(onBus: 0) }
        engine.stop()
    }

    private func setupAudioMeter() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { return }

        input.installTap(onBus: 0, bufferSize: 512, format: format) { [weak self] buffer, _ in
            guard let self = self, let samples = buffer.floatChannelData?[0] else { return }
            let n = Int(buffer.frameLength)
            guard n >= 64 else { return }
            let chunk = max(1, n / 6)
            var nextLevels: [CGFloat] = []
            for b in 0..<6 {
                var rms: Float = 0
                vDSP_rmsqv(samples.advanced(by: b * chunk), 1, &rms, vDSP_Length(chunk))
                let db = 20 * log10(max(rms, 0.00001))
                let normalized = CGFloat(max(0, min(1, (db + 55) / 40)))
                nextLevels.append(normalized)
            }
            DispatchQueue.main.async { self.bandLevels = nextLevels }
        }
        tapReady = true
        try? engine.start()
    }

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
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<6 {
            let target: CGFloat
            if playing {
                let energy = bandLevels[i]
                target = minFloors[i] + (maxPeaks[i] - minFloors[i]) * energy
            } else {
                target = 3.2
            }
            let speed: CGFloat = target > currentHeights[i] ? 0.42 : 0.20
            currentHeights[i] += (target - currentHeights[i]) * speed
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
