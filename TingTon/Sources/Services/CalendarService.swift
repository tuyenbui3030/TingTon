import Foundation
import EventKit

protocol CalendarProviding: AnyObject {
    var isAuthorized: Bool { get }
    /// Busy intervals in [start, end]; empty when unauthorized.
    func busyIntervals(from start: Date, to end: Date) -> [DateInterval]
}

/// Read-only EventKit access. Permission is requested only through `requestAccess()`.
final class CalendarService: CalendarProviding {
    private let store = EKEventStore()

    init() {}

    var isAuthorized: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17, *) {
            return status == .fullAccess
        } else {
            return status == .authorized
        }
    }

    func requestAccess() async -> Bool {
        do {
            if #available(iOS 17, *) {
                return try await store.requestFullAccessToEvents()
            } else {
                return try await store.requestAccess(to: .event)
            }
        } catch {
            return false
        }
    }

    func busyIntervals(from start: Date, to end: Date) -> [DateInterval] {
        guard isAuthorized, end > start else { return [] }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        var result: [DateInterval] = []
        for event in store.events(matching: predicate) {
            if event.isAllDay || event.availability == .free { continue }
            guard let s = event.startDate, let e = event.endDate, e >= s else { continue }
            result.append(DateInterval(start: s, end: e))
        }
        return result
    }
}
