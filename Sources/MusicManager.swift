import SwiftUI
import MediaPlayer

struct LyricLine {
    let time: TimeInterval
    let text: String
}

class MusicManager: ObservableObject {
    @Published var isPlaying = false
    @Published var title = "Nothing"
    @Published var artist = "Nothing's playing!"
    @Published var lyrics = "Could Not Find Lyrics!"
    @Published var showLyrics = true
    @Published var isFavorite = false
    @Published var elapsed: TimeInterval = 0
    @Published var duration: TimeInterval = 1
    @Published var artwork: UIImage? = nil
    @Published var gradTop = Color.white.opacity(0.14)
    @Published var gradBottom = Color.white.opacity(0.06)

    private let player = MPMusicPlayerController.systemMusicPlayer
    private var timer: Timer?
    private var syncedLines: [LyricLine] = []
    private var lastTrackKey = ""

    init() {
        MPMediaLibrary.requestAuthorization { _ in }
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        isPlaying = (player.playbackState == .playing)
        guard let item = player.nowPlayingItem else {
            title = "Nothing"
            artist = "Nothing's playing!"
            artwork = nil
            syncedLines = []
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
            syncedLines = []
            let embedded = item.lyrics?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !embedded.isEmpty {
                lyrics = embedded
            } else {
                lyrics = "Loading lyrics..."
                fetchSyncedLyrics(track: newTitle, artist: newArtist)
            }
            if let img = item.artwork?.image(at: CGSize(width: 200, height: 200)) {
                artwork = img
                extractGradient(from: img)
            } else {
                artwork = nil
                gradTop = Color(red: 0.45, green: 0.28, blue: 0.72)
                gradBottom = Color(red: 0.78, green: 0.52, blue: 0.36)
            }
        }

        duration = max(item.playbackDuration, 1)
        elapsed = player.currentPlaybackTime

        if !syncedLines.isEmpty {
            if let current = syncedLines.last(where: { elapsed >= $0.time }) {
                lyrics = current.text
            } else if let first = syncedLines.first {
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

    private func fetchSyncedLyrics(track: String, artist: String) {
        let cleanTrack = track.replacingOccurrences(of: "\\s*[\\(\\[].*?[\\)\\]]", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var comps = URLComponents(string: "https://lrclib.net")
        comps?.queryItems = [
            URLQueryItem(name: "track_name", value: cleanTrack),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        guard let url = comps?.url else { lyrics = "Could Not Find Lyrics!"; return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let self = self,
                  let data = data,
                  let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let hit = list.first(where: { !(($0["syncedLyrics"] as? String) ?? "").isEmpty }) ?? list.first else {
                DispatchQueue.main.async { self?.lyrics = "Could Not Find Lyrics!" }
                return
            }
            let synced = (hit["syncedLyrics"] as? String) ?? ""
            let plain = (hit["plainLyrics"] as? String) ?? ""
            DispatchQueue.main.async {
                if !synced.isEmpty {
                    self.syncedLines = self.parseLRC(synced)
                } else if !plain.isEmpty {
                    self.lyrics = plain
                } else {
                    self.lyrics = "Could Not Find Lyrics!"
                }
            }
        }.resume()
    }

    private func parseLRC(_ raw: String) -> [LyricLine] {
        var result: [LyricLine] = []
        for line in raw.components(separatedBy: .newlines) {
            guard line.hasPrefix("["), let close = line.firstIndex(of: "]") else { continue }
            let stamp = String(line[line.index(after: line.startIndex)..<close])
            let text = String(line[line.index(after: close)...]).trimmingCharacters(in: .whitespaces)
            let parts = stamp.split(separator: ":")
            if parts.count == 2, let m = Double(parts[0]), let s = Double(parts[1]), !text.isEmpty {
                result.append(LyricLine(time: m * 60 + s, text: text))
            }
        }
        return result
    }

    private func extractGradient(from image: UIImage) {
        guard let cg = image.cgImage, let data = cg.dataProvider?.data, let ptr = CFDataGetBytePtr(data) else { return }
        let w = cg.width, h = cg.height, bpp = cg.bitsPerPixel / 8, bpr = cg.bytesPerRow
        func sample(x: Int, y: Int) -> Color {
            let offset = y * bpr + x * bpp
            return Color(red: Double(ptr[offset])/255, green: Double(ptr[offset+1])/255, blue: Double(ptr[offset+2])/255)
        }
        gradTop = sample(x: w / 5, y: h / 5)
        gradBottom = sample(x: (w * 4) / 5, y: (h * 4) / 5)
    }
}
