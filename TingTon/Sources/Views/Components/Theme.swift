import SwiftUI

enum Theme {
    static let accent: Color = Color.accentColor
    static let card: Color = Color(.secondarySystemGroupedBackground)
    static let voice: Color = Color(red: 1.0, green: 0.42, blue: 0.36)
    static let silent: Color = Color.indigo
    static let quiet: Color = Color.gray
    static let cornerRadius: CGFloat = 16

    static func color(for mode: NotificationMode) -> Color {
        switch mode {
        case .voice: return voice
        case .silent: return silent
        case .quiet: return quiet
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
