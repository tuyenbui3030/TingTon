import Foundation

enum NotificationMode: String, Codable, CaseIterable, Identifiable {
    case voice, silent, quiet

    var id: String { rawValue }

    /// SF Symbol name.
    var symbol: String {
        switch self {
        case .voice: return "speaker.wave.2"
        case .silent: return "bell.slash"
        case .quiet: return "moon"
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
    /// SF Symbol name.
    var symbol: String
    var category: VoiceCategory
    var time: TimeOfDay
    var recurrence: Recurrence
    var notificationMode: NotificationMode
    var sound: ReminderSound
    var enabled: Bool
    var createdAt: Date

    init(id: UUID = UUID(),
         title: String,
         symbol: String? = nil,
         category: VoiceCategory = .generic,
         time: TimeOfDay,
         recurrence: Recurrence = .daily,
         notificationMode: NotificationMode = .voice,
         sound: ReminderSound = .voicePack,
         enabled: Bool = true,
         createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.symbol = symbol ?? category.symbol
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
                 symbol: category.symbol,
                 category: category,
                 time: time,
                 recurrence: recurrence)
    }

    static let symbolChoices: [String] = [
        "pill.fill", "phone.fill", "cart.fill", "book.fill", "dumbbell.fill", "bed.double.fill",
        "pawprint.fill", "leaf.fill", "house.fill", "car.fill", "envelope.fill", "creditcard.fill",
        "gift.fill", "sun.max.fill", "moon.fill", "star.fill", "heart.fill", "cross.case.fill",
        "figure.run", "figure.walk", "drop.fill", "eye", "cup.and.saucer.fill", "fork.knife",
        "laptopcomputer", "flag.checkered", "bell.fill", "calendar", "checklist", "music.note"
    ]

    private enum CodingKeys: String, CodingKey {
        case id, title, symbol, category, time, recurrence, notificationMode, sound, enabled, createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        category = try c.decode(VoiceCategory.self, forKey: .category)
        symbol = try c.decodeIfPresent(String.self, forKey: .symbol) ?? category.symbol
        time = try c.decode(TimeOfDay.self, forKey: .time)
        recurrence = try c.decode(Recurrence.self, forKey: .recurrence)
        notificationMode = try c.decode(NotificationMode.self, forKey: .notificationMode)
        sound = try c.decode(ReminderSound.self, forKey: .sound)
        enabled = try c.decode(Bool.self, forKey: .enabled)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(symbol, forKey: .symbol)
        try c.encode(category, forKey: .category)
        try c.encode(time, forKey: .time)
        try c.encode(recurrence, forKey: .recurrence)
        try c.encode(notificationMode, forKey: .notificationMode)
        try c.encode(sound, forKey: .sound)
        try c.encode(enabled, forKey: .enabled)
        try c.encode(createdAt, forKey: .createdAt)
    }
}
