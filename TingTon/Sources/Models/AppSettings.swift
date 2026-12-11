import Foundation

struct AppSettings: Codable, Equatable {
    var quietWindows: [QuietWindow] = []
    var quietPolicy: QuietHoursPolicy = .deliverQuietly
    var personality: Personality = .friend
    var calendarAware: Bool = false
    var silencedUntil: Date? = nil
    var hasOnboarded: Bool = false
    var officeProfile: OfficeProfile = .default
    /// category raw → recent line ids, oldest first
    var recentLineIDs: [String: [String]] = [:]

    init() {}

    // Forward/backward compatible: every key is optional on disk.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        quietWindows = try c.decodeIfPresent([QuietWindow].self, forKey: .quietWindows) ?? []
        quietPolicy = try c.decodeIfPresent(QuietHoursPolicy.self, forKey: .quietPolicy) ?? .deliverQuietly
        personality = try c.decodeIfPresent(Personality.self, forKey: .personality) ?? .friend
        calendarAware = try c.decodeIfPresent(Bool.self, forKey: .calendarAware) ?? false
        silencedUntil = try c.decodeIfPresent(Date.self, forKey: .silencedUntil)
        hasOnboarded = try c.decodeIfPresent(Bool.self, forKey: .hasOnboarded) ?? false
        officeProfile = try c.decodeIfPresent(OfficeProfile.self, forKey: .officeProfile) ?? .default
        recentLineIDs = try c.decodeIfPresent([String: [String]].self, forKey: .recentLineIDs) ?? [:]
    }

    /// True when any enabled window contains the time of day of `date`.
    func isInQuietHours(_ date: Date, calendar: Calendar = .current) -> Bool {
        let t = TimeOfDay(date: date, calendar: calendar)
        return quietWindows.contains { $0.enabled && $0.contains(t) }
    }

    func isSilenced(at date: Date) -> Bool {
        guard let until = silencedUntil else { return false }
        return date < until
    }
}
