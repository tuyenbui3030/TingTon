import Foundation
import UserNotifications
@testable import TingTon

/// Records requests in memory, thread-safe.
final class MockNotificationCenterClient: NotificationCenterClient {
    private let lock = NSLock()
    private var stored: [UNNotificationRequest] = []

    var requests: [UNNotificationRequest] {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    var identifiers: [String] { requests.map { $0.identifier } }

    func add(_ request: UNNotificationRequest) async throws {
        record(request)
    }

    func pendingRequestIdentifiers() async -> [String] {
        identifiers
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        lock.lock()
        defer { lock.unlock() }
        let ids = Set(identifiers)
        stored.removeAll { ids.contains($0.identifier) }
    }

    /// Pre-populates a pending request (e.g. a stale or snooze id).
    func seed(_ identifier: String) {
        let content = UNMutableNotificationContent()
        content.title = "seed"
        record(UNNotificationRequest(identifier: identifier, content: content, trigger: nil))
    }

    private func record(_ request: UNNotificationRequest) {
        lock.lock()
        defer { lock.unlock() }
        stored.removeAll { $0.identifier == request.identifier }
        stored.append(request)
    }
}

/// Polls `condition` (up to `timeout` seconds). Conditions should only touch thread-safe state (the mock).
func eventually(timeout: TimeInterval = 2.5, _ condition: () -> Bool) async -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if condition() { return true }
        try? await Task.sleep(nanoseconds: 50_000_000)
    }
    return condition()
}

/// Test pack with audio files on every line.
func makeTestVoicePack() -> VoicePack {
    VoicePack(personality: .friend, version: 1, lines: [
        "generic": [VoiceLine(id: "g1", text: "Tíng ton! generic", audioFile: "g1.wav"),
                    VoiceLine(id: "g2", text: "Tíng ton! generic 2", audioFile: "g2.wav")],
        "water": [VoiceLine(id: "w1", text: "Tíng ton! nước", audioFile: "w1.wav"),
                  VoiceLine(id: "w2", text: "Tíng ton! nước 2", audioFile: "w2.wav")]
    ])
}

func makeTempSoundsDirectory() -> URL {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("TingTonServiceTests-\(UUID().uuidString)", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
}
