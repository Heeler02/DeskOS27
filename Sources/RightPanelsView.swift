import SwiftUI

struct TopRightClockCard: View {
    @ObservedObject var state: DashboardState
    var onTapSettings: () -> Void
    var onTapTimer: () -> Void

    @State private var now = Date()
    private let clockTick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var timeString: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "h:mm"
        return fmt.string(from: now)
    }

    private var timerString: String {
        let m = state.timerRemaining / 60
        let s = state.timerRemaining % 60
        return String(format: "%d:%02d", m, s)
    }

    var body: some View {
        LiquidGlassCard {
            HStack(spacing: 14) {
                if state.isTimerRunning {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(timeString)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(timerString)
                            .font(.system(size: 38, weight: .heavy, design: .rounded))
                            .foregroundColor(Color(red: 0.96, green: 0.72, blue: 0.28))
                        Text(state.timerEndText)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.75))
                    }
                } else {
                    AnalogClockView(date: now)
                        .frame(width: 78, height: 78)
                    Text(timeString)
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }

                Spacer(minLength: 4)

                VStack(spacing: 12) {
                    Button(action: onTapSettings) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.white.opacity(0.88))
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Button(action: onTapTimer) {
                        Image(systemName: state.isTimerRunning ? "xmark.circle.fill" : "timer")
                            .font(.system(size: 22))
                            .foregroundColor(state.isTimerRunning ? .red : .white.opacity(0.88))
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .onReceive(clockTick) { now = $0 }
    }
}

struct AnalogClockView: View {
    var date: Date

    var body: some View {
        let cal = Calendar.current
        let hour = Double(cal.component(.hour, from: date) % 12)
        let min = Double(cal.component(.minute, from: date))
        let hourAngle = Angle.degrees((hour + min / 60.0) * 30.0)
        let minAngle = Angle.degrees(min * 6.0)

        ZStack {
            Circle().fill(Color.white.opacity(0.08))
            Rectangle()
                .fill(Color.white)
                .frame(width: 4, height: 22)
                .cornerRadius(2)
                .offset(y: -9)
                .rotationEffect(hourAngle)
            Rectangle()
                .fill(Color.white.opacity(0.9))
                .frame(width: 3, height: 30)
                .cornerRadius(1.5)
                .offset(y: -13)
                .rotationEffect(minAngle)
            Circle().fill(Color.white).frame(width: 6, height: 6)
        }
    }
}

struct BottomRightMusicCard: View {
    @ObservedObject var music: MusicManager

    private func formatTime(_ sec: TimeInterval) -> String {
        let s = max(0, Int(sec))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    private var showingLyricsNow: Bool {
        music.title != "Nothing" && music.hasLyrics && music.showLyrics && !music.lyrics.isEmpty
    }

    var body: some View {
        LiquidGlassCard(topColor: music.gradTop.opacity(0.85), bottomColor: music.gradBottom.opacity(0.85)) {
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    if let art = music.artwork {
                        Image(uiImage: art)
                            .resizable()
                            .scaledToFill()
                            .frame(width: showingLyricsNow ? 52 : 64, height: showingLyricsNow ? 52 : 64)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.14))
                            Image(systemName: "music.note")
                                .font(.system(size: showingLyricsNow ? 22 : 26))
                                .foregroundColor(.white.opacity(0.75))
                        }
                        .frame(width: showingLyricsNow ? 52 : 64, height: showingLyricsNow ? 52 : 64)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(music.title)
                            .font(.system(size: showingLyricsNow ? 16 : 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Text(music.artist)
                            .font(.system(size: showingLyricsNow ? 13 : 15, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.78))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 6)
                    AudioVisualizer(isPlaying: music.isPlaying)
                }

                Spacer(minLength: 2)

                if showingLyricsNow {
                    Text(music.lyrics)
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 6)
                }

                Spacer(minLength: 2)

                if music.title != "Nothing" {
                    VStack(spacing: 8) {
                        HStack(spacing: 8) {
                            Text(formatTime(music.elapsed))
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.25)).frame(height: 5)
                                    Capsule().fill(Color.white)
                                        .frame(width: geo.size.width * CGFloat(min(1, music.elapsed / music.duration)), height: 5)
                                }
                            }
                            .frame(height: 5)
                            Text("-\(formatTime(music.duration - music.elapsed))")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))
                        }

                        HStack(spacing: 26) {
                            if music.hasLyrics {
                                Button(action: { music.showLyrics.toggle() }) {
                                    Image(systemName: "quote.bubble.fill")
                                        .font(.system(size: 17))
                                        .foregroundColor(music.showLyrics ? .white : .white.opacity(0.45))
                                }
                            }
                            Button(action: { music.prevTrack() }) {
                                Image(systemName: "backward.fill").font(.system(size: 20)).foregroundColor(.white)
                            }
                            Button(action: { music.togglePlay() }) {
                                Image(systemName: music.isPlaying ? "pause.fill" : "play.fill")
                                    .font(.system(size: 24)).foregroundColor(.white)
                            }
                            Button(action: { music.nextTrack() }) {
                                Image(systemName: "forward.fill").font(.system(size: 20)).foregroundColor(.white)
                            }
                            Button(action: { music.toggleFavorite() }) {
                                Image(systemName: music.isFavorite ? "star.fill" : "star")
                                    .font(.system(size: 18))
                                    .foregroundColor(music.isFavorite ? .yellow : .white.opacity(0.8))
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.22))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(18)
        }
    }
}
