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
    private var favorites: Set<String> = []

    init() {
        if let saved = UserDefaults.standard.stringArray(forKey: "dos_favs") { favorites = Set(saved) }
        MPMediaLibrary.requestAuthorization { _ in }
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in self?.refresh() }
    }

    func refresh() {
        isPlaying = (player.playbackState == .playing)
        guard let item = player.nowPlayingItem else {
            title = "Nothing"; artist = "Nothing's playing!"; lyrics = ""; hasLyrics = false
            artwork = nil; timedLines = []; lastTrackKey = ""; isFavorite = false
            gradTop = Color.white.opacity(0.14); gradBottom = Color.white.opacity(0.06)
            return
        }

        let newTitle = item.title ?? "Unknown Track"
        let newArtist = item.artist ?? "Unknown Artist"
        let key = "\(newTitle)-\(newArtist)"
        isFavorite = favorites.contains(key)

        if key != lastTrackKey {
            lastTrackKey = key; title = newTitle; artist = newArtist
            timedLines = []; lyrics = ""; hasLyrics = false
            fetchLyrics(track: newTitle, artist: newArtist)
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
        if !timedLines.isEmpty {
            hasLyrics = true
            lyrics = (timedLines.last(where: { elapsed >= $0.time }) ?? timedLines.first)?.text ?? ""
        }
    }

    func togglePlay() { isPlaying ? player.pause() : player.play(); refresh() }
    func nextTrack() { player.skipToNextItem(); refresh() }
    func prevTrack() { player.skipToPreviousItem(); refresh() }
    func toggleFavorite() {
        guard !lastTrackKey.isEmpty else { return }
        if favorites.contains(lastTrackKey) { favorites.remove(lastTrackKey); isFavorite = false }
        else { favorites.insert(lastTrackKey); isFavorite = true }
        UserDefaults.standard.set(Array(favorites), forKey: "dos_favs")
    }

    private func fetchLyrics(track: String, artist: String) {
        let base = track.components(separatedBy: " (").first?.components(separatedBy: " [").first ?? track
        var comps = URLComponents(string: "https://lrclib.net")
        comps?.queryItems = [URLQueryItem(name: "q", value: "\(base) \(artist)")]
        guard let url = comps?.url else { return }

        var req = URLRequest(url: url)
        req.setValue("DeskOS27/1.0", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: req) { [weak self] data, _, _ in
            guard let self = self, let data = data,
                  let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let hit = list.first(where: { !(($0["syncedLyrics"] as? String) ?? "").isEmpty }) ?? list.first else {
                DispatchQueue.main.async { self?.hasLyrics = false; self?.lyrics = "" }
                return
            }
            let synced = (hit["syncedLyrics"] as? String) ?? ""
            let plain = (hit["plainLyrics"] as? String) ?? ""
            DispatchQueue.main.async {
                if !synced.isEmpty {
                    self.timedLines = self.parseLRC(synced)
                    self.hasLyrics = !self.timedLines.isEmpty
                } else if !plain.isEmpty {
                    self.lyrics = plain; self.hasLyrics = true
                } else {
                    self.hasLyrics = false; self.lyrics = ""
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

