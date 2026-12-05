import SwiftUI
import MediaPlayer

class MusicManager: ObservableObject {
    @Published var isPlaying = false
    @Published var title = "Nothing"
    @Published var artist = "Nothing's playing!"
    @Published var elapsed: TimeInterval = 0
    @Published var duration: TimeInterval = 1
    @Published var artwork: UIImage? = nil
    @Published var gradTop = Color.white.opacity(0.14)
    @Published var gradBottom = Color.white.opacity(0.06)

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: Timer?
    private var lastTrackKey = ""

    init() {
        MPMediaLibrary.requestAuthorization { _ in }
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in self?.refresh() }
    }

    func refresh() {
        isPlaying = (player.playbackState == .playing)
        guard let item = player.nowPlayingItem else {
            title = "Nothing"; artist = "Nothing's playing!"
            artwork = nil; lastTrackKey = ""
            gradTop = Color.white.opacity(0.14); gradBottom = Color.white.opacity(0.06)
            return
        }

        let newTitle = item.title ?? "Unknown Track"
        let newArtist = item.artist ?? "Unknown Artist"
        let key = "\(newTitle)-\(newArtist)"

        if key != lastTrackKey {
            lastTrackKey = key; title = newTitle; artist = newArtist
            if let img = item.artwork?.image(at: CGSize(width: 200, height: 200)) {
                artwork = img; extractGradient(from: img)
            } else {
                artwork = nil
                gradTop = Color(red: 0.45, green: 0.28, blue: 0.72)
                gradBottom = Color(red: 0.78, green: 0.52, blue: 0.36)
            }
        }

        duration = max(item.playbackDuration, 1)
        elapsed = player.currentPlaybackTime
    }

    func togglePlay() { isPlaying ? player.pause() : player.play(); refresh() }
    func nextTrack() { player.skipToNextItem(); refresh() }
    func prevTrack() { player.skipToPreviousItem(); refresh() }

    private func extractGradient(from image: UIImage) {
        guard let cg = image.cgImage, let data = cg.dataProvider?.data, let ptr = CFDataGetBytePtr(data), CFDataGetLength(data) > 0 else { return }
        let w = cg.width, h = cg.height, bpp = cg.bitsPerPixel / 8, bpr = cg.bytesPerRow, len = CFDataGetLength(data)
        func sample(x: Int, y: Int) -> Color {
            let off = y * bpr + x * bpp
            guard off + 2 < len else { return Color(red: 0.45, green: 0.28, blue: 0.72) }
            return Color(red: Double(ptr[off])/255, green: Double(ptr[off+1])/255, blue: Double(ptr[off+2])/255)
        }
        gradTop = sample(x: w / 5, y: h / 5); gradBottom = sample(x: (w * 4) / 5, y: (h * 4) / 5)
    }
}
