import SwiftUI
import UIKit

/// Pushed from the Home toolbar inside the Home NavigationStack (no own NavigationStack).
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore

    @State private var calendarDenied = false

    init() {}

    private var settings: AppSettings { settingsStore.settings }
    private var isSilenced: Bool { settings.isSilenced(at: Date()) }

    var body: some View {
        List {
            silenceSection
            quietSection
            voiceSection
            notificationsSection
            aboutSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Cài đặt")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.refreshAuthorization() }
    }

    // MARK: Silence

    private var silenceSection: some View {
        Section {
            Menu {
                Button("Im 1 tiếng") {
                    Haptics.tap()
                    model.silence(for: 3600)
                }
                Button("Im đến 8:00 sáng mai") {
                    Haptics.tap()
                    model.silence(for: Self.secondsUntilTomorrowMorning())
                }
                if isSilenced {
                    Button("Bật lại âm thanh") {
                        Haptics.tap()
                        model.cancelSilence()
                    }
                }
            } label: {
                SettingsRow(title: "Tạm im", symbol: "bell.slash.fill", color: .indigo, value: silenceValue)
                    .foregroundColor(.primary)
            }
        } footer: {
            Text("Trong lúc tạm im, nhắc nhở vẫn hiện nhưng không phát âm thanh.")
        }
    }

    private var silenceValue: String {
        if let until = settings.silencedUntil, isSilenced {
            return "Đến \(Self.timeFormatter.string(from: until))"
        }
        return "Tắt"
    }

    // MARK: Quiet hours + calendar

    private var quietSection: some View {
        Section {
            NavigationLink {
                QuietHoursView()
            } label: {
                SettingsRow(title: "Giờ yên tĩnh", symbol: "moon.fill", color: .indigo, value: quietSummary)
            }
            .accessibilityIdentifier("quietHoursRow")

            Toggle(isOn: calendarBinding) {
                SettingsRow(title: "Tự im khi đang họp", symbol: "calendar", color: .red)
            }
            .accessibilityIdentifier("calendarToggle")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if calendarDenied {
                    Text("Tíng Ton chưa được phép xem Lịch. Bật quyền Lịch trong Cài đặt của iOS.")
                    Button("Mở Cài đặt") { Self.openSystemSettings() }
                        .font(.footnote)
                }
                Text("Chỉ đọc lịch trên máy để biết lúc nào bạn bận. Không gửi đi đâu cả.")
            }
        }
    }

    private var quietSummary: String {
        let active = settings.quietWindows.filter { $0.enabled }.count
        return active == 0 ? "Tắt" : "\(active) khoảng"
    }

    private var calendarBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.calendarAware },
            set: { newValue in
                Haptics.tap()
                Task {
                    let result = await model.setCalendarAware(newValue)
                    calendarDenied = newValue && !result
                }
            }
        )
    }

    // MARK: Voice & sounds

    private var voiceSection: some View {
        Section {
            NavigationLink {
                PersonalityView()
            } label: {
                SettingsRow(title: "Giọng nói", symbol: "waveform", color: .orange, value: settings.personality.name)
            }
            .accessibilityIdentifier("personalityRow")

            NavigationLink {
                CustomSoundsView()
            } label: {
                SettingsRow(title: "Âm thanh của bạn", symbol: "mic.fill", color: .pink,
                            value: model.soundStore.sounds.isEmpty ? nil : "\(model.soundStore.sounds.count)")
            }
            .accessibilityIdentifier("customSoundsRow")
        }
    }

    // MARK: Notifications

    private var notificationsSection: some View {
        Section {
            NavigationLink {
                NotificationsSettingsView()
            } label: {
                SettingsRow(title: "Thông báo", symbol: "bell.badge.fill", color: .red, value: model.authorization.statusText)
            }
        } footer: {
            Text("Chế độ Focus và công tắc im lặng của iPhone luôn được tôn trọng. iOS chỉ giữ tối đa 64 thông báo đã hẹn, nên thỉnh thoảng hãy mở Tíng Ton để nạp lại lịch.")
        }
    }

    // MARK: Privacy & About

    private var aboutSection: some View {
        Section {
            NavigationLink {
                PrivacyView()
            } label: {
                SettingsRow(title: "Quyền riêng tư", symbol: "hand.raised.fill", color: .blue)
            }
            NavigationLink {
                AboutView()
            } label: {
                SettingsRow(title: "Giới thiệu", symbol: "info.circle.fill", color: .gray)
            }
        }
    }

    // MARK: Helpers

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static func secondsUntilTomorrowMorning() -> TimeInterval {
        let cal = Calendar.current
        let now = Date()
        let target = cal.nextDate(after: now,
                                  matching: DateComponents(hour: 8, minute: 0),
                                  matchingPolicy: .nextTime) ?? now.addingTimeInterval(8 * 3600)
        return max(60, target.timeIntervalSince(now))
    }

    static func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

extension NotificationAuthorization {
    var statusText: String {
        switch self {
        case .notDetermined: return "Chưa bật"
        case .denied: return "Tắt"
        case .authorized: return "Bật"
        }
    }
}
