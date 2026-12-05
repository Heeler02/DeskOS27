import SwiftUI
import MediaPlayer

class MusicManager: ObservableObject {
    @Published var isPlaying = false
    @Published var title = "Nothing"
    @Published var artist = "Nothing's playing!"
    @Published var lyrics = ""
    @Published var hasLyrics = false
    @Published var showLyrics = true
    @Published var isFavorite = false
    @Published var elapsed: TimeInterval = 0
    @Published var duration: TimeInterval = 1
    @Published var artwork: UIImage? = nil
    @Published var gradTop = Color.white.opacity(0.14)
    @Published var gradBottom = Color.white.opacity(0.06)

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: Timer?
    private var timedLines: [(time: TimeInterval, text: String)] = []
    private var lastTrackKey = ""

    init() {
        MPMediaLibrary.requestAuthorization { _ in }
        timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        isPlaying = (player.playbackState == .playing)
        guard let item = player.nowPlayingItem else {
            title = "Nothing"
            artist = "Nothing's playing!"
            lyrics = ""
            hasLyrics = false
            artwork = nil
            timedLines = []
            lastTrackKey = ""
            gradTop = Color.white.opacity(0.14)
            gradBottom = Color.white.opacity(0.06)
            return
        }

        let newTitle = item.title ?? "Unknown Track"
        let newArtist = item.artist ?? "Unknown Artist"
        let key = "\(newTitle)-\(newArtist)"
        isFavorite = (item.rating >= 4)

        if key != lastTrackKey {
            lastTrackKey = key
            title = newTitle
            artist = newArtist
            timedLines = []
            lyrics = ""
            hasLyrics = false
            fetchLyrics(query: "\(newTitle) \(newArtist)")

            if let img = item.artwork?.image(at: CGSize(width: 200, height: 200)) {
                artwork = img
                extractGradientSafe(from: img)
            } else {
                artwork = nil
                gradTop = Color(red: 0.45, green: 0.28, blue: 0.72)
                gradBottom = Color(red: 0.78, green: 0.52, blue: 0.36)
            }
        }

        duration = max(item.playbackDuration, 1)
        elapsed = player.currentPlaybackTime

        if !timedLines.isEmpty {
            hasLyrics = true
            if let active = timedLines.last(where: { elapsed >= $0.time }) {
                lyrics = active.text
            } else if let first = timedLines.first {
                lyrics = first.text
            }
        }
    }

    func togglePlay() { isPlaying ? player.pause() : player.play(); refresh() }
    func nextTrack() { player.skipToNextItem(); refresh() }
    func prevTrack() { player.skipToPreviousItem(); refresh() }
    func toggleFavorite() {
        let nextState = !isFavorite
        isFavorite = nextState
        player.nowPlayingItem?.setValue(nextState ? 5 : 0, forKey: "rating")
    }

    private func fetchLyrics(query: String) {
        var comps = URLComponents(string: "https://lrclib.net")
        comps?.queryItems = [URLQueryItem(name: "q", value: query)]
        guard let url = comps?.url else { return }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let self = self,
                  let data = data,
                  let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let hit = list.first(where: { !(($0["syncedLyrics"] as? String) ?? "").isEmpty }) ?? list.first else {
                DispatchQueue.main.async {
                    self?.hasLyrics = false
                    self?.lyrics = ""
                }
                return
            }
            let synced = (hit["syncedLyrics"] as? String) ?? ""
            let plain = (hit["plainLyrics"] as? String) ?? ""
            DispatchQueue.main.async {
                if !synced.isEmpty {
                    self.timedLines = self.parseLRC(synced)
                    self.hasLyrics = !self.timedLines.isEmpty
                } else if !plain.isEmpty {
                    self.lyrics = plain
                    self.hasLyrics = true
                } else {
                    self.hasLyrics = false
                    self.lyrics = ""
                }
            }
        }.resume()
    }

    private func parseLRC(_ raw: String) -> [(time: TimeInterval, text: String)] {
        var result: [(TimeInterval, String)] = []
        for line in raw.components(separatedBy: .newlines) {
            guard line.hasPrefix("["), let close = line.firstIndex(of: "]") else { continue }
            let stamp = String(line[line.index(after: line.startIndex)..<close])
            let text = String(line[line.index(after: close)...]).trimmingCharacters(in: .whitespaces)
            let parts = stamp.split(separator: ":")
            if parts.count == 2, let m = Double(parts[0]), let s = Double(parts[1]), !text.isEmpty {
                result.append((m * 60 + s, text))
            }
        }
        return result
    }

    private func extractGradientSafe(from image: UIImage) {
        let size = CGSize(width: 10, height: 10)
        UIGraphicsBeginImageContextWithOptions(size, true, 1.0)
        image.draw(in: CGRect(origin: .zero, size: size))
        let thumb = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        guard let cg = thumb?.cgImage,
              let data = cg.dataProvider?.data,
              let ptr = CFDataGetBytePtr(data),
              CFDataGetLength(data) >= 400 else {
            gradTop = Color(red: 0.45, green: 0.28, blue: 0.72)
            gradBottom = Color(red: 0.78, green: 0.52, blue: 0.36)
            return
        }
        let bpr = cg.bytesPerRow
        let bpp = max(4, cg.bitsPerPixel / 8)
        func sample(x: Int, y: Int) -> Color {
            let off = y * bpr + x * bpp
            guard off + 2 < CFDataGetLength(data) else { return Color.white.opacity(0.14) }
            return Color(red: Double(ptr[off]) / 255.0, green: Double(ptr[off + 1]) / 255.0, blue: Double(ptr[off + 2]) / 255.0)
        }
        gradTop = sample(x: 2, y: 2)
        gradBottom = sample(x: 7, y: 7)
    }
}
