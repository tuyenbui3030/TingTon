import SwiftUI
import UIKit

private struct EditorTarget: Identifiable {
    let id = UUID()
    let reminder: Reminder?
}

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var reminderStore: ReminderStore
    @EnvironmentObject private var settingsStore: SettingsStore

    @State private var editorTarget: EditorTarget?
    @State private var showOffice = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            content(now: context.date)
        }
        .sheet(item: $editorTarget) { target in
            ReminderEditorView(reminder: target.reminder)
        }
        .sheet(isPresented: $showOffice) {
            OfficeModeView()
        }
    }

    // MARK: - Content

    private func content(now: Date) -> some View {
        let reminders = reminderStore.sortedByTime
        let todayItems = model.todayItems(now: now)
        let todayReminders = reminders.filter { hasOccurrenceToday($0, now: now) }
        let todayIDs = Set(todayReminders.map { $0.id })
        let others = reminders.filter { !todayIDs.contains($0.id) }

        return List {
            if model.isSilenced, let until = model.silencedUntil {
                Section {
                    HStack {
                        Label("Đang tạm im đến \(TimeOfDay(date: until).formatted)", systemImage: "bell.slash")
                        Spacer(minLength: 8)
                        Button("Bật lại") {
                            Haptics.tap()
                            model.cancelSilence()
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("silenceButton")
                    }
                }
            }

            if model.authorization != .authorized {
                permissionSection
            }

            if reminders.isEmpty {
                Section {
                    emptyState
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            } else {
                if !todayReminders.isEmpty {
                    Section("Hôm nay") {
                        ForEach(todayReminders) { reminder in
                            row(reminder, reason: reason(for: reminder, in: todayItems))
                        }
                    }
                }
                if !others.isEmpty {
                    Section("Ngày khác") {
                        ForEach(others) { reminder in
                            row(reminder, reason: nil)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("homeList")
        .navigationTitle("Tíng Ton")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Cài đặt")
                .accessibilityIdentifier("settingsButton")
            }
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                moreMenu
                Button {
                    Haptics.tap()
                    editorTarget = EditorTarget(reminder: nil)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Thêm nhắc nhở")
                .accessibilityIdentifier("addReminderButton")
            }
        }
    }

    // MARK: - Pieces

    private var moreMenu: some View {
        Menu {
            Button("Tạm im 1 tiếng") {
                model.silence(for: 3600)
            }
            Button("Im đến 8:00 sáng mai") {
                silenceUntilTomorrowMorning()
            }
            if model.isSilenced {
                Button("Bật lại âm thanh") {
                    model.cancelSilence()
                }
            }
            Divider()
            Button("Office Mode…") {
                showOffice = true
            }
            .accessibilityIdentifier("officeModeButton")
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel("Thêm")
        .accessibilityIdentifier("moreMenu")
    }

    private var permissionSection: some View {
        Section {
            Text(model.authorization == .denied
                 ? "Thông báo đang tắt. Bật lại trong Cài đặt để nhận nhắc nhở."
                 : "Chưa bật thông báo. Cần bật thì tôi mới nhắc được.")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Button(model.authorization == .denied ? "Mở Cài đặt" : "Bật thông báo") {
                Haptics.tap()
                if model.authorization == .denied {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } else {
                    Task { _ = await model.requestNotificationPermission() }
                }
            }
            .accessibilityIdentifier("permissionButton")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "bell")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
                .padding(.bottom, 8)
                .accessibilityHidden(true)
            Text("Chưa có nhắc nhở")
                .font(.title3.weight(.semibold))
            Text("Thêm một cái, tôi nhắc đúng giờ.")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Button {
                Haptics.tap()
                editorTarget = EditorTarget(reminder: nil)
            } label: {
                Text("Thêm nhắc nhở")
                    .padding(.horizontal, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.top, 12)
            .accessibilityIdentifier("emptyStateAddButton")
            Button("Tạo lịch Office Mode") {
                Haptics.tap()
                showOffice = true
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)
            .accessibilityIdentifier("emptyStateOfficeButton")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
        .padding(.bottom, 24)
    }

    private func row(_ reminder: Reminder, reason: OverrideReason?) -> some View {
        ReminderRow(
            reminder: reminder,
            reason: reminder.enabled ? reason : nil,
            onTap: { editorTarget = EditorTarget(reminder: reminder) },
            onToggle: { on in
                Haptics.tap()
                model.setEnabled(on, for: reminder.id)
            }
        )
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                Haptics.warning()
                model.deleteReminder(id: reminder.id)
            } label: {
                Label("Xoá", systemImage: "trash")
            }
        }
    }

    // MARK: - Helpers

    private func hasOccurrenceToday(_ reminder: Reminder, now: Date) -> Bool {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        guard let nextDay = cal.date(byAdding: .day, value: 1, to: start) else { return false }
        return !RecurrenceEngine.occurrences(
            of: reminder,
            after: start.addingTimeInterval(-1),
            through: nextDay.addingTimeInterval(-1),
            calendar: cal
        ).isEmpty
    }

    /// Override reason of today's next upcoming occurrence (nil if none overridden or all passed).
    private func reason(for reminder: Reminder, in items: [TodayItem]) -> OverrideReason? {
        items.first { $0.reminder.id == reminder.id && !$0.isPast }?.reason
    }

    private func silenceUntilTomorrowMorning() {
        let cal = Calendar.current
        guard let tomorrow = cal.date(byAdding: .day, value: 1, to: Date()),
              let target = cal.date(bySettingHour: 8, minute: 0, second: 0, of: tomorrow) else { return }
        model.silence(for: target.timeIntervalSinceNow)
    }
}
