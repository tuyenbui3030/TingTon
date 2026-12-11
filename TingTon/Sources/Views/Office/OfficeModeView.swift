import SwiftUI

struct OfficeModeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore
    @Environment(\.dismiss) private var dismiss

    @State private var profile: OfficeProfile = .default
    @State private var loaded = false
    @State private var preview: [Reminder]?

    private var isValid: Bool {
        profile.workStart < profile.lunchStart
            && profile.lunchStart < profile.lunchEnd
            && profile.lunchEnd < profile.workEnd
    }

    private var canGenerate: Bool { isValid && !profile.days.isEmpty }

    var body: some View {
        NavigationStack {
            Group {
                if preview != nil {
                    previewList
                } else {
                    form
                }
            }
            .navigationTitle("Office Mode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if preview != nil {
                        Button("Quay lại") {
                            Haptics.tap()
                            preview = nil
                        }
                        .accessibilityIdentifier("officeBackButton")
                    } else {
                        Button("Huỷ") { dismiss() }
                            .accessibilityIdentifier("officeCancelButton")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if let items = preview {
                        Button("Lưu") { save(items) }
                            .disabled(items.isEmpty)
                            .accessibilityIdentifier("officeSaveButton")
                    } else {
                        Button("Tạo lịch") {
                            Haptics.tap()
                            preview = OfficeRoutineGenerator.generate(from: profile)
                        }
                        .disabled(!canGenerate)
                        .accessibilityIdentifier("officeGenerateButton")
                    }
                }
            }
        }
        .onAppear {
            if !loaded {
                profile = settingsStore.settings.officeProfile
                loaded = true
            }
        }
    }

    // MARK: - Form

    private var form: some View {
        Form {
            Section("Giờ làm") {
                DatePicker("Bắt đầu", selection: timeBinding($profile.workStart), displayedComponents: .hourAndMinute)
                DatePicker("Kết thúc", selection: timeBinding($profile.workEnd), displayedComponents: .hourAndMinute)
            }
            Section("Nghỉ trưa") {
                DatePicker("Từ", selection: timeBinding($profile.lunchStart), displayedComponents: .hourAndMinute)
                DatePicker("Đến", selection: timeBinding($profile.lunchEnd), displayedComponents: .hourAndMinute)
            }
            Section {
                NavigationLink {
                    WeekdayPickerView(selection: $profile.days, title: "Ngày")
                } label: {
                    HStack {
                        Text("Ngày")
                        Spacer()
                        Text(Recurrence.weekly(days: profile.days).displayName)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                .accessibilityIdentifier("officeDaysRow")
            }
            Section {
                ForEach(VoiceCategory.officeActivities) { cat in
                    Toggle(isOn: activityBinding(cat)) {
                        Label {
                            Text(cat.defaultTitle)
                        } icon: {
                            Image(systemName: cat.symbol)
                                .foregroundColor(Theme.color(for: cat))
                        }
                    }
                    .accessibilityIdentifier("officeActivity_\(cat.rawValue)")
                }
            } header: {
                Text("Nhắc")
            } footer: {
                if !isValid {
                    Text("Giờ chưa hợp lý: bắt đầu phải trước nghỉ trưa, nghỉ trưa phải trước kết thúc.")
                        .foregroundColor(.red)
                } else if profile.days.isEmpty {
                    Text("Chọn ít nhất một ngày làm việc.")
                        .foregroundColor(.red)
                }
            }
        }
    }

    private func activityBinding(_ cat: VoiceCategory) -> Binding<Bool> {
        Binding(
            get: { profile.activities.contains(cat) },
            set: { on in
                if on { profile.activities.insert(cat) } else { profile.activities.remove(cat) }
            }
        )
    }

    // MARK: - Preview

    private var previewList: some View {
        let items = preview ?? []
        return List {
            Section {
                ForEach(items) { r in
                    HStack(spacing: 10) {
                        Label {
                            Text(r.title).lineLimit(2)
                        } icon: {
                            Image(systemName: r.symbol)
                                .foregroundColor(Theme.color(for: r.category))
                        }
                        Spacer(minLength: 4)
                        DatePicker("", selection: previewTimeBinding(r.id), displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            Haptics.tap()
                            preview?.removeAll { $0.id == r.id }
                        } label: {
                            Label("Bỏ", systemImage: "trash")
                        }
                    }
                }
            } footer: {
                if items.isEmpty {
                    Text("Đã bỏ hết. Quay lại để tạo lịch khác.")
                } else {
                    Text("Chỉnh giờ hoặc vuốt để bỏ bớt.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("officePreviewList")
    }

    private func previewTimeBinding(_ id: UUID) -> Binding<Date> {
        Binding<Date>(
            get: {
                let t = preview?.first(where: { $0.id == id })?.time ?? TimeOfDay(hour: 9, minute: 0)
                return t.date(on: Date())
            },
            set: { newDate in
                guard let idx = preview?.firstIndex(where: { $0.id == id }) else { return }
                preview?[idx].time = TimeOfDay(date: newDate)
            }
        )
    }

    private func save(_ items: [Reminder]) {
        guard !items.isEmpty else { return }
        Haptics.success()
        model.addReminders(items.sorted { $0.time < $1.time })
        let saved = profile
        model.updateSettings { $0.officeProfile = saved }
        dismiss()
    }
}
