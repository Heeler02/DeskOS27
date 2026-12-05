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
    @State private var heights: [CGFloat] = [4, 4, 4, 4, 4, 4]
    private let beat = Timer.publish(every: 0.16, on: .main, in: .common).autoconnect()
    private let scales: [CGFloat] = [0.55, 0.85, 1.0, 0.95, 0.75, 0.5]

    var body: some View {
        HStack(spacing: 2.5) {
            ForEach(0..<6, id: \.self) { i in
                Capsule()
                    .fill(Color.white.opacity(0.92))
                    .frame(width: 2.8, height: heights[i])
            }
        }
        .frame(height: 20)
        .onReceive(beat) { _ in
            withAnimation(.easeInOut(duration: 0.14)) {
                if isPlaying {
                    heights = (0..<6).map { i in
                        max(4, CGFloat.random(in: 7...20) * scales[i])
                    }
                } else {
                    heights = [4, 4, 4, 4, 4, 4]
                }
            }
        }
    }
}

    private func barHeight(for index: Int) -> CGFloat {
        guard isPlaying else { return 5 }
        let heights: [CGFloat] = [14, 8, 17, 10]
        return phase == 0 ? 6 : heights[index % heights.count]
    }
}
