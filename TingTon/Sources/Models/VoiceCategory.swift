import Foundation

enum VoiceCategory: String, Codable, CaseIterable, Identifiable {
    case water, walk, eyes, stretch, breakTime, startWork, lunch, endWork, generic

    var id: String { rawValue }

    /// SF Symbol name.
    var symbol: String {
        switch self {
        case .water: return "drop.fill"
        case .walk: return "figure.walk"
        case .eyes: return "eye"
        case .stretch: return "figure.flexibility"
        case .breakTime: return "cup.and.saucer.fill"
        case .startWork: return "laptopcomputer"
        case .lunch: return "fork.knife"
        case .endWork: return "flag.checkered"
        case .generic: return "bell.fill"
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
