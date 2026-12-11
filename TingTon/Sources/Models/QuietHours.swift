import Foundation

struct QuietWindow: Codable, Hashable, Identifiable {
    var id: UUID
    var start: TimeOfDay
    var end: TimeOfDay
    var enabled: Bool

    init(id: UUID = UUID(), start: TimeOfDay, end: TimeOfDay, enabled: Bool = true) {
        self.id = id
        self.start = start
        self.end = end
        self.enabled = enabled
    }

    /// start <= t < end; wraps over midnight when end < start; start == end → false.
    func contains(_ time: TimeOfDay) -> Bool {
        if start == end { return false }
        if start < end {
            return time >= start && time < end
        }
        return time >= start || time < end
    }

    /// "22:00 – 08:00"
    var displayName: String {
        "\(start.formatted) – \(end.formatted)"
    }
}

enum QuietHoursPolicy: String, Codable, CaseIterable, Identifiable {
    case deliverQuietly, skip

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deliverQuietly: return "Vẫn nhắc, nhưng lặng lẽ"
        case .skip: return "Bỏ qua luôn"
        }
    }
}
