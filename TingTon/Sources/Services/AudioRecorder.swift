import Foundation
import Combine
import AVFoundation

/// Records up to 10 s of mono 16-bit PCM into a temporary .caf. The microphone permission is
/// requested on the first `start()` only.
final class AudioRecorder: NSObject, ObservableObject, AVAudioRecorderDelegate {
    static let maxDuration: TimeInterval = 10

    @Published private(set) var isRecording = false
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var level: Float = 0
    @Published private(set) var permissionDenied = false
    @Published private(set) var lastRecordingURL: URL?

    private var recorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var timer: Timer?

    /// Asks mic permission on first use; false if denied or the recorder could not start.
    func start() async -> Bool {
        let granted = await Self.requestPermission()
        return await MainActor.run { self.beginRecording(granted: granted) }
    }

    func stop() {
        onMain { [weak self] in
            guard let self = self else { return }
            self.recorder?.stop()
            self.finish()
        }
    }

    /// Deletes the last recording (if any).
    func discard() {
        onMain { [weak self] in
            guard let self = self else { return }
            if self.isRecording {
                self.recorder?.stop()
                self.finish()
            }
            if let url = self.lastRecordingURL {
                try? FileManager.default.removeItem(at: url)
            }
            self.lastRecordingURL = nil
            self.elapsed = 0
            self.level = 0
        }
    }

    // MARK: - Private

    /// Runs synchronously when already on the main thread so callers see the result immediately.
    private func onMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }

    private static func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    private func beginRecording(granted: Bool) -> Bool {
        permissionDenied = !granted
        guard granted else { return false }

        if let old = lastRecordingURL {
            try? FileManager.default.removeItem(at: old)
            lastRecordingURL = nil
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("recording-\(UUID().uuidString).caf")
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 44_100.0,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsNonInterleaved: false
            ]
            let newRecorder = try AVAudioRecorder(url: url, settings: settings)
            newRecorder.delegate = self
            newRecorder.isMeteringEnabled = true
            guard newRecorder.prepareToRecord(), newRecorder.record(forDuration: Self.maxDuration) else {
                return false
            }
            recorder = newRecorder
            recordingURL = url
            elapsed = 0
            level = 0
            isRecording = true

            timer?.invalidate()
            let newTimer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
                self?.tick()
            }
            RunLoop.main.add(newTimer, forMode: .common)
            timer = newTimer
            return true
        } catch {
            return false
        }
    }

    private func tick() {
        guard let recorder = recorder, recorder.isRecording else { return }
        recorder.updateMeters()
        elapsed = min(recorder.currentTime, Self.maxDuration)
        let power = recorder.averagePower(forChannel: 0)   // -160...0 dB
        level = max(0, min(1, (power + 50) / 50))
    }

    /// Idempotent: stops the timer and publishes the finished file.
    private func finish() {
        timer?.invalidate()
        timer = nil
        guard isRecording || recordingURL != nil else { return }
        if let recorder = recorder {
            elapsed = min(recorder.currentTime, Self.maxDuration)
        }
        isRecording = false
        level = 0
        if let url = recordingURL, FileManager.default.fileExists(atPath: url.path) {
            lastRecordingURL = url
        }
        recordingURL = nil
        recorder = nil
    }

    // MARK: - AVAudioRecorderDelegate

    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.finish()
        }
    }

    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        DispatchQueue.main.async { [weak self] in
            self?.finish()
        }
    }
}
