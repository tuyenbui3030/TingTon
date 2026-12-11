import SwiftUI

enum Theme {
    static let accent: Color = Color.accentColor

    static func color(for category: VoiceCategory) -> Color {
        switch category {
        case .water: return .blue
        case .walk: return .green
        case .eyes: return .teal
        case .stretch: return .mint
        case .breakTime: return .brown
        case .startWork: return .indigo
        case .lunch: return .orange
        case .endWork: return .purple
        case .generic: return .accentColor
        }
    }

    static func color(for mode: NotificationMode) -> Color {
        switch mode {
        case .voice: return .accentColor
        case .silent: return .indigo
        case .quiet: return .gray
        }
    }
}

/// Date <-> TimeOfDay bridging for DatePicker(.hourAndMinute).
func timeBinding(_ time: Binding<TimeOfDay>) -> Binding<Date> {
    Binding<Date>(
        get: { time.wrappedValue.date(on: Date()) },
        set: { time.wrappedValue = TimeOfDay(date: $0) }
    )
}
