import Foundation
import Combine
import AVFoundation

/// Plays short previews (bundled voice lines or the user's custom sounds). Call from the main thread.
final class AudioPreviewPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var playingID: String?
    private var player: AVAudioPlayer?

    /// Looks in the app bundle first, then in Library/Sounds. Tapping the same id again stops playback.
    func play(fileName: String, id: String) {
        if let bundled = Bundle.main.url(forResource: fileName, withExtension: nil) {
            play(url: bundled, id: id)
            return
        }
        let library = CustomSoundStore.librarySoundsDirectory().appendingPathComponent(fileName)
        if FileManager.default.fileExists(atPath: library.path) {
            play(url: library, id: id)
        } else {
            stop()
        }
    }

    func play(url: URL, id: String) {
        if playingID == id {
            stop()
            return
        }
        stop()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.prepareToPlay()
            guard newPlayer.play() else {
                playingID = nil
                return
            }
            player = newPlayer
            playingID = id
        } catch {
            player = nil
            playingID = nil
        }
    }

    func stop() {
        player?.stop()
        player = nil
        if playingID != nil {
            playingID = nil
        }
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ finished: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.player === finished else { return }
            self.player = nil
            self.playingID = nil
        }
    }

    func audioPlayerDecodeErrorDidOccur(_ failed: AVAudioPlayer, error: Error?) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.player === failed else { return }
            self.player = nil
            self.playingID = nil
        }
    }
}
