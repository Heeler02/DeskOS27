import SwiftUI
import MediaPlayer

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
    private var lastTrackKey = ""

    private typealias MRGetNowPlayingInfoFn = @convention(c) (DispatchQueue, @escaping ([String: Any]) -> Void) -> Void
    private var getMRInfo: MRGetNowPlayingInfoFn?

    init() {
        MPMediaLibrary.requestAuthorization { _ in }
        if let handle = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW),
           let sym = dlsym(handle, "MRMediaRemoteGetNowPlayingInfo") {
            getMRInfo = unsafeBitCast(sym, to: MRGetNowPlayingInfoFn.self)
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        isPlaying = (player.playbackState == .playing)
        getMRInfo?(DispatchQueue.main) { [weak self] info in
            self?.applyNowPlaying(mrInfo: info)
        }
        if getMRInfo == nil {
            applyNowPlaying(mrInfo: [:])
        }
    }

    private func applyNowPlaying(mrInfo: [String: Any]) {
        let item = player.nowPlayingItem
        let mrTitle = mrInfo["kMRMediaRemoteNowPlayingInfoTitle"] as? String
        let mrArtist = mrInfo["kMRMediaRemoteNowPlayingInfoArtist"] as? String
        let activeTitle = item?.title ?? mrTitle

        guard let resolvedTitle = activeTitle, !resolvedTitle.isEmpty else {
            title = "Nothing"
            artist = "Nothing's playing!"
            artwork = nil
            lastTrackKey = ""
            gradTop = Color.white.opacity(0.14)
            gradBottom = Color.white.opacity(0.06)
            return
        }

        let resolvedArtist = item?.artist ?? mrArtist ?? "Unknown Artist"
        let key = "\(resolvedTitle)-\(resolvedArtist)"
        if let item = item { isFavorite = (item.rating >= 4) }

        if let rate = mrInfo["kMRMediaRemoteNowPlayingInfoPlaybackRate"] as? Double {
            isPlaying = rate > 0
        }

        let mrLyrics = (mrInfo["kMRMediaRemoteNowPlayingInfoLyrics"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let itemLyrics = item?.lyrics?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let liveLyrics = !mrLyrics.isEmpty ? mrLyrics : itemLyrics

        if key != lastTrackKey {
            lastTrackKey = key
            title = resolvedTitle
            artist = resolvedArtist
            lyrics = liveLyrics.isEmpty ? "Could Not Find Lyrics!" : liveLyrics

            if let img = item?.artwork?.image(at: CGSize(width: 200, height: 200)) {
                artwork = img
                extractGradient(from: img)
            } else if let artData = mrInfo["kMRMediaRemoteNowPlayingInfoArtworkData"] as? Data,
                      let img = UIImage(data: artData) {
                artwork = img
                extractGradient(from: img)
            } else {
                artwork = nil
                gradTop = Color(red: 0.45, green: 0.28, blue: 0.72)
                gradBottom = Color(red: 0.78, green: 0.52, blue: 0.36)
            }
        } else if !liveLyrics.isEmpty && lyrics != liveLyrics {
            lyrics = liveLyrics
        }

        duration = max(item?.playbackDuration ?? (mrInfo["kMRMediaRemoteNowPlayingInfoDuration"] as? TimeInterval) ?? 1, 1)
        elapsed = item != nil ? player.currentPlaybackTime : ((mrInfo["kMRMediaRemoteNowPlayingInfoElapsedTime"] as? TimeInterval) ?? 0)
    }

    func togglePlay() { isPlaying ? player.pause() : player.play(); refresh() }
    func nextTrack() { player.skipToNextItem(); refresh() }
    func prevTrack() { player.skipToPreviousItem(); refresh() }
    func toggleFavorite() {
        let nextState = !isFavorite
        isFavorite = nextState
        player.nowPlayingItem?.setValue(nextState ? 5 : 0, forKey: "rating")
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
