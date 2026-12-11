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
        let today = model.todayItems(now: now)

        return List {
            Section {
                SilencePill(
                    silencedUntil: model.isSilenced ? model.silencedUntil : nil,
                    onSilence: {
                        Haptics.tap()
                        model.silence(for: 3600)
                    },
                    onResume: {
                        Haptics.tap()
                        model.cancelSilence()
                    }
                )
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))

                if model.authorization != .authorized {
                    PermissionCard(authorization: model.authorization)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                }
            }

            if reminders.isEmpty {
                Section {
                    EmptyStateCard(
                        onAdd: { editorTarget = EditorTarget(reminder: nil) },
                        onOffice: { showOffice = true }
                    )
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            } else {
                Section("Hôm nay") {
                    if today.isEmpty {
                        Text("Hôm nay trống trơn. Rảnh ghê.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(today) { item in
                            TodayRow(item: item)
                        }
                    }
                }

                Section("Tất cả nhắc nhở") {
                    ForEach(reminders) { reminder in
                        ReminderRow(
                            reminder: reminder,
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
                }
            }
        }
        .accessibilityIdentifier("homeList")
        .navigationTitle(Self.greeting(for: now))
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
                Button {
                    Haptics.tap()
                    showOffice = true
                } label: {
                    Image(systemName: "briefcase")
                }
                .accessibilityLabel("Office Mode")
                .accessibilityIdentifier("officeModeButton")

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

    static func greeting(for date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 5..<11: return "Chào buổi sáng 👋"
        case 11..<13: return "Trưa rồi 🍜"
        case 13..<18: return "Chiều rồi ☕"
        case 18..<22: return "Tối rồi 🌆"
        default: return "Khuya rồi 🌙"
        }
    }
}
