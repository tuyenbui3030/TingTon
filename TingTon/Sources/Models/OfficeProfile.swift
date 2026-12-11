import Foundation

struct OfficeProfile: Codable, Equatable {
    var workStart: TimeOfDay
    var workEnd: TimeOfDay
    var lunchStart: TimeOfDay
    var lunchEnd: TimeOfDay
    var days: Set<Weekday>
    var activities: Set<VoiceCategory>

    static let `default` = OfficeProfile(
        workStart: TimeOfDay(hour: 9, minute: 0),
        workEnd: TimeOfDay(hour: 17, minute: 30),
        lunchStart: TimeOfDay(hour: 12, minute: 0),
        lunchEnd: TimeOfDay(hour: 13, minute: 0),
        days: Weekday.workdays,
        activities: Set(VoiceCategory.officeActivities)
    )
}
