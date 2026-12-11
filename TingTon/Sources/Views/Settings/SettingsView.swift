import SwiftUI
import UIKit

/// Pushed from the Home toolbar inside the Home NavigationStack (no own NavigationStack).
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore

    @State private var calendarDenied = false

    init() {}

    private var settings: AppSettings { settingsStore.settings }

    var body: some View {
        List {
            silenceSection
            quietSection
            calendarSection
            voiceSection
            soundsSection
            notificationsSection
            privacySection
            aboutSection
        }
        .navigationTitle("Cài đặt")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.refreshAuthorization() }
    }

    // MARK: Silence

    private var silenceSection: some View {
        Section {
            if let until = settings.silencedUntil, settings.isSilenced(at: Date()) {
                Label("Đang im tới \(Self.timeFormatter.string(from: until))", systemImage: "bell.slash.fill")
                    .foregroundColor(Theme.accent)
                Button {
                    Haptics.tap()
                    model.cancelSilence()
                } label: {
                    Label("Bật lại", systemImage: "bell")
                }
            } else {
                Button {
                    Haptics.tap()
                    model.silence(for: 3600)
                } label: {
                    Label("Im 1 tiếng", systemImage: "bell.slash")
                }
                Button {
                    Haptics.tap()
                    model.silence(for: Self.secondsUntilTomorrowMorning())
                } label: {
                    Label("Im tới sáng mai 08:00", systemImage: "sunrise")
                }
            }
        } header: {
            Text("🔕 Tạm im")
        } footer: {
            Text("Trong lúc im, nhắc nhở vẫn hiện nhưng không kêu.")
        }
    }

    // MARK: Quiet hours

    private var quietSection: some View {
        Section {
            NavigationLink {
                QuietHoursView()
            } label: {
                HStack {
                    Label("Giờ yên tĩnh", systemImage: "moon.zzz")
                    Spacer()
                    Text(quietSummary)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .accessibilityIdentifier("quietHoursRow")
        } header: {
            Text("🌙 Giờ yên tĩnh")
        }
    }

    private var quietSummary: String {
        let active = settings.quietWindows.filter { $0.enabled }.count
        return active == 0 ? "Tắt" : "\(active) khoảng"
    }

    // MARK: Calendar

    private var calendarSection: some View {
        Section {
            Toggle(isOn: calendarBinding) {
                Label("Tự im khi đang họp", systemImage: "calendar")
            }
            .accessibilityIdentifier("calendarToggle")
            if calendarDenied {
                Text("Tôi chưa được phép xem lịch. Bật quyền Lịch trong Cài đặt iOS nhé.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Button("Mở Cài đặt") { Self.openSystemSettings() }
            }
        } header: {
            Text("📅 Lịch")
        } footer: {
            Text("Chỉ đọc lịch trên máy để biết lúc nào bạn bận. Không gửi đi đâu cả.")
        }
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
                HStack {
                    Label("Giọng & tính cách", systemImage: "face.smiling")
                    Spacer()
                    Text("\(settings.personality.emoji) \(settings.personality.name)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .accessibilityIdentifier("personalityRow")
        } header: {
            Text("😏 Giọng & tính cách")
        }
    }

    private var soundsSection: some View {
        Section {
            NavigationLink {
                CustomSoundsView()
            } label: {
                HStack {
                    Label("Âm thanh của bạn", systemImage: "waveform")
                    Spacer()
                    Text("\(model.soundStore.sounds.count)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .accessibilityIdentifier("customSoundsRow")
        } header: {
            Text("🎙️ Âm thanh của bạn")
        }
    }

    // MARK: Notifications

    private var notificationsSection: some View {
        Section {
            HStack {
                Label("Trạng thái", systemImage: "bell.badge")
                Spacer()
                Text(authorizationText)
                    .foregroundColor(authorizationColor)
            }
            switch model.authorization {
            case .notDetermined:
                Button("Bật thông báo") {
                    Task { _ = await model.requestNotificationPermission() }
                }
            case .denied:
                Button("Mở Cài đặt iOS") { Self.openSystemSettings() }
            case .authorized:
                EmptyView()
            }
            Button {
                Haptics.tap()
                model.sendTestNotification()
            } label: {
                Label("Gửi thử 1 tíng ton", systemImage: "paperplane")
            }
            .disabled(model.authorization != .authorized)
            HStack {
                Label("Đang lên lịch", systemImage: "clock.badge")
                Spacer()
                Text("\(model.pendingCount) thông báo")
                    .foregroundColor(.secondary)
            }
        } header: {
            Text("🔔 Thông báo")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text("• Chế độ Focus / Không làm phiền và công tắc im lặng của iPhone luôn được tôn trọng — tôi không lách đâu.")
                Text("• iOS chỉ giữ tối đa 64 thông báo đã hẹn, nên thỉnh thoảng hãy mở app để nạp lại lịch.")
                Text("• File âm thanh thông báo dài tối đa 30 giây; âm của bạn được cắt còn 10 giây.")
            }
        }
    }

    private var authorizationText: String {
        switch model.authorization {
        case .notDetermined: return "Chưa hỏi"
        case .denied: return "Đang tắt"
        case .authorized: return "Đang bật"
        }
    }

    private var authorizationColor: Color {
        switch model.authorization {
        case .authorized: return .green
        case .denied: return .red
        case .notDetermined: return .secondary
        }
    }

    // MARK: Privacy & About

    private var privacySection: some View {
        Section {
            Text("Tíng Ton không có tài khoản, không dùng internet, không có phân tích hay quảng cáo. Mọi nhắc nhở, âm thanh và cài đặt chỉ nằm trên máy của bạn.")
                .font(.subheadline)
        } header: {
            Text("🔒 Quyền riêng tư")
        }
    }

    private var aboutSection: some View {
        Section {
            NavigationLink {
                AboutView()
            } label: {
                Label("Giới thiệu", systemImage: "info.circle")
            }
        } header: {
            Text("ℹ️ Giới thiệu")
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
