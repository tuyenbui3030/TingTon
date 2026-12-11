import Foundation
import UserNotifications

/// Thin seam over `UNUserNotificationCenter` so scheduling is testable.
protocol NotificationCenterClient: AnyObject {
    func add(_ request: UNNotificationRequest) async throws
    func pendingRequestIdentifiers() async -> [String]
    func removePendingRequests(withIdentifiers identifiers: [String])
}

/// Real implementation backed by `UNUserNotificationCenter.current()`.
final class SystemNotificationCenterClient: NotificationCenterClient {
    init() {}

    func add(_ request: UNNotificationRequest) async throws {
        try await UNUserNotificationCenter.current().add(request)
    }

    func pendingRequestIdentifiers() async -> [String] {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return requests.map { $0.identifier }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}

/// In-memory client used for UI tests: records requests, never talks to the system.
final class NoopNotificationCenterClient: NotificationCenterClient {
    private let lock = NSLock()
    private var stored: [UNNotificationRequest] = []

    init() {}

    /// Requests recorded so far.
    var requests: [UNNotificationRequest] {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    func add(_ request: UNNotificationRequest) async throws {
        record(request)
    }

    func pendingRequestIdentifiers() async -> [String] {
        requests.map { $0.identifier }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        lock.lock()
        defer { lock.unlock() }
        let ids = Set(identifiers)
        stored.removeAll { ids.contains($0.identifier) }
    }

    private func record(_ request: UNNotificationRequest) {
        lock.lock()
        defer { lock.unlock() }
        stored.removeAll { $0.identifier == request.identifier }
        stored.append(request)
    }
}
