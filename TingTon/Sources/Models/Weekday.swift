import Foundation

/// Weekday using `Calendar` weekday numbers (Sunday = 1).
enum Weekday: Int, Codable, CaseIterable, Identifiable, Comparable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    var id: Int { rawValue }

    var shortName: String {
        switch self {
        case .sunday: return "CN"
        case .monday: return "T2"
        case .tuesday: return "T3"
        case .wednesday: return "T4"
        case .thursday: return "T5"
        case .friday: return "T6"
        case .saturday: return "T7"
        }
    }

    var fullName: String {
        switch self {
        case .sunday: return "Chủ Nhật"
        case .monday: return "Thứ Hai"
        case .tuesday: return "Thứ Ba"
        case .wednesday: return "Thứ Tư"
        case .thursday: return "Thứ Năm"
        case .friday: return "Thứ Sáu"
        case .saturday: return "Thứ Bảy"
        }
    }

    static let workdays: Set<Weekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]
    static let weekend: Set<Weekday> = [.saturday, .sunday]
    static let mondayFirst: [Weekday] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]

    /// Position in the Monday-first week (Monday 0 ... Sunday 6).
    private var mondayFirstIndex: Int { (rawValue + 5) % 7 }

    static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.mondayFirstIndex < rhs.mondayFirstIndex
    }
}
