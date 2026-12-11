import Foundation
import AppIntents

/// "Im Tíng Ton 1 tiếng" — reachable from Shortcuts, Siri and Spotlight.
struct SilenceRemindersIntent: AppIntent {
    static let title: LocalizedStringResource = "Im Tíng Ton 1 tiếng"
    static let description = IntentDescription("Tạm im mọi nhắc nhở của Tíng Ton trong 1 tiếng.")
    static let openAppWhenRun: Bool = false

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run {
            AppModel.shared.silence(for: 3600)
        }
        return .result(dialog: "Đã tạm im 1 tiếng.")
    }
}

struct TingTonShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SilenceRemindersIntent(),
            phrases: [
                "Im \(.applicationName) 1 tiếng",
                "Silence \(.applicationName)"
            ]
        )
    }
}
