import Foundation
import AVFAudio
import Combine

@MainActor
final class AudioPlayerService: ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var currentClipId: UUID?
    @Published var playbackRate: Float = 1.0

    private var player: AVAudioPlayer?

    func play(url: URL, clipId: UUID) {
        stop()
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = AudioPlayerDelegate.shared
            player?.enableRate = true
            player?.rate = playbackRate
            player?.play()
            duration = player?.duration ?? 0
            currentClipId = clipId
            isPlaying = true
            startTimer()
        } catch {
            print("Playback error: \(error)")
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func resume() {
        player?.play()
        isPlaying = true
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        currentClipId = nil
        timer?.invalidate()
    }

    func setPlaybackRate(_ rate: Float) {
        playbackRate = rate
        player?.rate = rate
    }

    func seek(to time: Double) {
        player?.currentTime = time
        currentTime = time
    }

    private var timer: Timer?

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let p = self.player else { return }
                self.currentTime = p.currentTime
                if !p.isPlaying && self.isPlaying {
                    self.isPlaying = false
                }
            }
        }
    }
}

private class AudioPlayerDelegate: NSObject, AVAudioPlayerDelegate {
    static let shared = AudioPlayerDelegate()
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        // Notification will be handled via polling in AudioPlayerService
    }
}
