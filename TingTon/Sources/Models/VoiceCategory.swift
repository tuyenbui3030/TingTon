import Foundation

enum VoiceCategory: String, Codable, CaseIterable, Identifiable {
    case water, walk, eyes, stretch, breakTime, startWork, lunch, endWork, generic

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .water: return "💧"
        case .walk: return "🚶"
        case .eyes: return "👀"
        case .stretch: return "🧘"
        case .breakTime: return "☕"
        case .startWork: return "🧑‍💻"
        case .lunch: return "🍜"
        case .endWork: return "🏁"
        case .generic: return "🛎️"
        }
    }

    var defaultTitle: String {
        switch self {
        case .water: return "Uống nước"
        case .walk: return "Đứng dậy đi bộ"
        case .eyes: return "Nghỉ mắt"
        case .stretch: return "Giãn cơ"
        case .breakTime: return "Giải lao"
        case .startWork: return "Vào việc"
        case .lunch: return "Ăn trưa"
        case .endWork: return "Tan làm"
        case .generic: return "Nhắc nhở"
        }
    }

    /// All except `.generic`, in declaration order.
    static var presets: [VoiceCategory] {
        allCases.filter { $0 != .generic }
    }

    static var officeActivities: [VoiceCategory] {
        [.water, .walk, .eyes, .stretch, .breakTime]
    }
}
