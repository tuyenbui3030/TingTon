import Foundation

enum Personality: String, Codable, CaseIterable, Identifiable {
    case friend, chill, roast, robot, corporate

    var id: String { rawValue }

    /// SF Symbol name.
    var symbol: String {
        switch self {
        case .friend: return "person.2.fill"
        case .chill: return "leaf.fill"
        case .roast: return "flame.fill"
        case .robot: return "cpu"
        case .corporate: return "briefcase.fill"
        }
    }

    var name: String {
        switch self {
        case .friend: return "Bạn thân"
        case .chill: return "Chill"
        case .roast: return "Cà khịa"
        case .robot: return "Robot"
        case .corporate: return "Sếp"
        }
    }

    var tagline: String {
        switch self {
        case .friend: return "Nhắc kiểu bạn thân, hơi cà khịa nhưng thương"
        case .chill: return "Nhẹ nhàng, không áp lực"
        case .roast: return "Nhắc xong còn được nghe mắng yêu"
        case .robot: return "Lạnh lùng, chính xác, vô cảm"
        case .corporate: return "Giọng sếp, deadline là chân ái"
        }
    }

    /// Only `.friend` ships in the MVP.
    var isAvailable: Bool { self == .friend }
}
