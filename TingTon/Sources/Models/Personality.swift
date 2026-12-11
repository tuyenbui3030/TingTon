import Foundation

enum Personality: String, Codable, CaseIterable, Identifiable {
    case friend, chill, roast, robot, corporate

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .friend: return "😏"
        case .chill: return "🙂"
        case .roast: return "🔥"
        case .robot: return "🤖"
        case .corporate: return "👔"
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
