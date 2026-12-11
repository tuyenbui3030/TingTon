import Foundation

enum NotificationMode: String, Codable, CaseIterable, Identifiable {
    case voice, silent, quiet

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .voice: return "🔊"
        case .silent: return "🔕"
        case .quiet: return "🫥"
        }
    }

    var title: String {
        switch self {
        case .voice: return "Có tiếng"
        case .silent: return "Im lặng"
        case .quiet: return "Lặng lẽ"
        }
    }

    var subtitle: String {
        switch self {
        case .voice: return "Hiện thông báo + phát giọng nói"
        case .silent: return "Hiện thông báo, không phát âm thanh"
        case .quiet: return "Không làm phiền — chỉ nằm trong Trung tâm thông báo"
        }
    }

    var rank: Int {
        switch self {
        case .voice: return 2
        case .silent: return 1
        case .quiet: return 0
        }
    }

    /// The lower-ranked of self / other.
    func capped(at other: NotificationMode) -> NotificationMode {
        other.rank < rank ? other : self
    }
}

enum ReminderSound: Codable, Hashable {
    /// Random line of `Reminder.category` from the current personality pack.
    case voicePack
    /// `CustomSound.id`
    case custom(id: UUID)
    /// iOS default notification sound.
    case systemDefault
}

struct Reminder: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var emoji: String
    var category: VoiceCategory
    var time: TimeOfDay
    var recurrence: Recurrence
    var notificationMode: NotificationMode
    var sound: ReminderSound
    var enabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         title: String,
         emoji: String,
         category: VoiceCategory = .generic,
         time: TimeOfDay,
         recurrence: Recurrence = .daily,
         notificationMode: NotificationMode = .voice,
         sound: ReminderSound = .voicePack,
         enabled: Bool = true,
         createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.category = category
        self.time = time
        self.recurrence = recurrence
        self.notificationMode = notificationMode
        self.sound = sound
        self.enabled = enabled
        self.createdAt = createdAt
    }

    static func preset(_ category: VoiceCategory,
                       time: TimeOfDay,
                       recurrence: Recurrence = .weekly(days: Weekday.workdays)) -> Reminder {
        Reminder(title: category.defaultTitle,
                 emoji: category.emoji,
                 category: category,
                 time: time,
                 recurrence: recurrence)
    }

    var displayTitle: String { "\(emoji) \(title)" }
}
