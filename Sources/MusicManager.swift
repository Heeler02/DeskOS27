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

    private var timer: Timer?
    private var timedLines: [(time: TimeInterval, text: String)] = []
    private var lastTrackKey = ""
    private var favorites: Set<String> = []

    init() {
        if let saved = UserDefaults.standard.stringArray(forKey: "dos_favs") {
            favorites = Set(saved)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            MPMediaLibrary.requestAuthorization { status in
                DispatchQueue.main.async {
                    if status == .authorized {
                        self?.startTimer()
                    }
                }
            }
        }
    }

    private func startTimer() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        guard MPMediaLibrary.authorizationStatus() == .authorized else { return }
        let player = MPMusicPlayerController.systemMusicPlayer
        isPlaying = (player.playbackState == .playing)

        guard let item = player.nowPlayingItem else {
            if title != "Nothing" {
                title = "Nothing"
                artist = "Nothing's playing!"
                lyrics = ""
                hasLyrics = false
                artwork = nil
                timedLines = []
                lastTrackKey = ""
                isFavorite = false
                gradTop = Color.white.opacity(0.14)
                gradBottom = Color.white.opacity(0.06)
            }
            return
        }

        let newTitle = item.title ?? "Unknown Track"
        let newArtist = item.artist ?? "Unknown Artist"
        let key = "\(newTitle)-\(newArtist)"
        isFavorite = favorites.contains(key)

        if key != lastTrackKey {
            lastTrackKey = key
            title = newTitle
            artist = newArtist
            timedLines = []
            lyrics = ""
            hasLyrics = false
            fetchLyrics(query: "\(newTitle) \(newArtist)")

            if let img = item.artwork?.image(at: CGSize(width: 140, height: 140)) {
                artwork = img
                extractGradientSafe(from: img)
            } else {
                artwork = nil
                gradTop = Color(red: 0.45, green: 0.28, blue: 0.72)
                gradBottom = Color(red: 0.78, green: 0.52, blue: 0.36)
            }
        }

        let dur = item.playbackDuration
        duration = dur.isFinite && dur > 0 ? dur : 1
        let cur = player.currentPlaybackTime
        elapsed = cur.isFinite && cur >= 0 ? cur : 0

        if !timedLines.isEmpty {
            hasLyrics = true
            if let active = timedLines.last(where: { elapsed >= $0.time }) {
                lyrics = active.text
            } else if let first = timedLines.first {
                lyrics = first.text
            }
        }
    }

    func togglePlay() {
        guard MPMediaLibrary.authorizationStatus() == .authorized else { return }
        let player = MPMusicPlayerController.systemMusicPlayer
        isPlaying ? player.pause() : player.play()
        refresh()
    }

    func nextTrack() {
        guard MPMediaLibrary.authorizationStatus() == .authorized else { return }
        MPMusicPlayerController.systemMusicPlayer.skipToNextItem()
        refresh()
    }

    func prevTrack() {
        guard MPMediaLibrary.authorizationStatus() == .authorized else { return }
        MPMusicPlayerController.systemMusicPlayer.skipToPreviousItem()
        refresh()
    }

    func toggleFavorite() {
        guard !lastTrackKey.isEmpty else { return }
        if favorites.contains(lastTrackKey) {
            favorites.remove(lastTrackKey)
            isFavorite = false
        } else {
            favorites.insert(lastTrackKey)
            isFavorite = true
        }
        UserDefaults.standard.set(Array(favorites), forKey: "dos_favs")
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
        let size = CGSize(width: 8, height: 8)
        UIGraphicsBeginImageContextWithOptions(size, true, 1.0)
        image.draw(in: CGRect(origin: .zero, size: size))
        let thumb = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        guard let cg = thumb?.cgImage,
              let data = cg.dataProvider?.data,
              let ptr = CFDataGetBytePtr(data),
              CFDataGetLength(data) >= 256 else {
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
        gradTop = sample(x: 1, y: 1)
        gradBottom = sample(x: 6, y: 6)
    }
}
