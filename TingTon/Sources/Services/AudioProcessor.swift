import Foundation
import AVFoundation

enum AudioProcessorError: LocalizedError {
    case unreadable, empty, conversionFailed

    var errorDescription: String? {
        switch self {
        case .unreadable: return "Không đọc được file âm thanh này."
        case .empty: return "File âm thanh trống trơn."
        case .conversionFailed: return "Không chuyển được âm thanh sang định dạng thông báo."
        }
    }
}

enum AudioProcessor {
    static let maxImportDuration: TimeInterval = 10

    /// Reads any AVAudioFile-readable file, trims to `maxDuration`, writes a mono 16-bit linear PCM
    /// `<uuid>.caf` into `directory` (notification sounds must be PCM/IMA4/µLaw/aLaw and ≤ 30 s).
    static func makeNotificationSound(from source: URL,
                                      directory: URL,
                                      maxDuration: TimeInterval = maxImportDuration) throws -> (fileName: String, duration: TimeInterval) {
        let input: AVAudioFile
        do {
            input = try AVAudioFile(forReading: source)
        } catch {
            throw AudioProcessorError.unreadable
        }
        guard input.length > 0 else { throw AudioProcessorError.empty }

        let inFormat = input.processingFormat
        let sampleRate = inFormat.sampleRate
        guard let outFormat = AVAudioFormat(commonFormat: .pcmFormatInt16,
                                            sampleRate: sampleRate,
                                            channels: 1,
                                            interleaved: true),
              let converter = AVAudioConverter(from: inFormat, to: outFormat) else {
            throw AudioProcessorError.conversionFailed
        }

        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let fileName = "\(UUID().uuidString).caf"
        let outURL = directory.appendingPathComponent(fileName)

        let fileSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]

        let maxFrames = AVAudioFramePosition(max(maxDuration, 0.1) * sampleRate)
        let totalFrames = min(input.length, maxFrames)
        let chunk: AVAudioFrameCount = 4096
        var writtenFrames: AVAudioFramePosition = 0

        do {
            let output: AVAudioFile
            do {
                output = try AVAudioFile(forWriting: outURL,
                                         settings: fileSettings,
                                         commonFormat: .pcmFormatInt16,
                                         interleaved: true)
            } catch {
                throw AudioProcessorError.conversionFailed
            }

            guard let inBuffer = AVAudioPCMBuffer(pcmFormat: inFormat, frameCapacity: chunk),
                  let outBuffer = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: chunk) else {
                throw AudioProcessorError.conversionFailed
            }

            // Reference-type counter: the converter's input block may be treated as @Sendable by newer SDKs,
            // which forbids mutating a captured local `var`.
            final class Counter { var value: AVAudioFramePosition = 0 }
            let framesRead = Counter()
            var finished = false
            while !finished {
                var convertError: NSError?
                let status = converter.convert(to: outBuffer, error: &convertError) { _, inputStatus in
                    if framesRead.value >= totalFrames {
                        inputStatus.pointee = .endOfStream
                        return nil
                    }
                    let toRead = AVAudioFrameCount(min(AVAudioFramePosition(chunk), totalFrames - framesRead.value))
                    inBuffer.frameLength = 0
                    do {
                        try input.read(into: inBuffer, frameCount: toRead)
                    } catch {
                        inputStatus.pointee = .endOfStream
                        return nil
                    }
                    if inBuffer.frameLength == 0 {
                        inputStatus.pointee = .endOfStream
                        return nil
                    }
                    framesRead.value += AVAudioFramePosition(inBuffer.frameLength)
                    inputStatus.pointee = .haveData
                    return inBuffer
                }

                switch status {
                case .error:
                    throw AudioProcessorError.conversionFailed
                case .endOfStream:
                    finished = true
                case .haveData, .inputRanDry:
                    break
                @unknown default:
                    finished = true
                }

                if outBuffer.frameLength > 0 {
                    do {
                        try output.write(from: outBuffer)
                    } catch {
                        throw AudioProcessorError.conversionFailed
                    }
                    writtenFrames += AVAudioFramePosition(outBuffer.frameLength)
                } else if status == .inputRanDry {
                    finished = true
                }
            }
        } catch {
            try? FileManager.default.removeItem(at: outURL)
            throw error
        }

        guard writtenFrames > 0 else {
            try? FileManager.default.removeItem(at: outURL)
            throw AudioProcessorError.empty
        }
        return (fileName, Double(writtenFrames) / sampleRate)
    }
}
