import SwiftUI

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

struct AudioVisualizer: View {
    var isPlaying: Bool
    private let scales: [CGFloat] = [0.55, 0.85, 1.0, 0.95, 0.75, 0.5]
    private let speeds: [Double] = [5.2, 6.8, 4.5, 7.3, 5.9, 6.1]
    private let phases: [Double] = [0.0, 1.3, 2.7, 0.8, 3.4, 1.9]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isPlaying)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: 2.5) {
                ForEach(0..<6, id: \.self) { i in
                    let wave1 = sin(t * speeds[i] + phases[i])
                    let wave2 = cos(t * (speeds[i] * 0.63) - phases[i])
                    let norm = (wave1 * 0.6 + wave2 * 0.4 + 1.0) * 0.5
                    let activeH = 4.0 + (16.0 * CGFloat(norm) * scales[i])
                    Capsule()
                        .fill(Color.white.opacity(0.92))
                        .frame(width: 2.8, height: isPlaying ? activeH : 4.0)
                        .animation(.easeOut(duration: 0.2), value: isPlaying)
                }
            }
            .frame(height: 20)
        }
    }
}
