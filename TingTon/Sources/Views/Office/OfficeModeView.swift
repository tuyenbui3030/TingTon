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
            .navigationTitle("🧑‍💻 Office Mode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                        .accessibilityIdentifier("officeCancelButton")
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
                DatePicker("Vào làm", selection: timeBinding($profile.workStart), displayedComponents: .hourAndMinute)
                DatePicker("Tan làm", selection: timeBinding($profile.workEnd), displayedComponents: .hourAndMinute)
            }
            Section("Nghỉ trưa") {
                DatePicker("Nghỉ trưa từ", selection: timeBinding($profile.lunchStart), displayedComponents: .hourAndMinute)
                DatePicker("Đến", selection: timeBinding($profile.lunchEnd), displayedComponents: .hourAndMinute)
            }
            Section("Ngày làm việc") {
                WeekdayChips(selection: $profile.days)
                    .padding(.vertical, 4)
            }
            Section("Nhắc những gì?") {
                ForEach(VoiceCategory.officeActivities) { cat in
                    Toggle("\(cat.emoji) \(cat.defaultTitle)", isOn: activityBinding(cat))
                        .accessibilityIdentifier("officeActivity_\(cat.rawValue)")
                }
            }
            Section {
                if !isValid {
                    Text("Giờ chưa hợp lý: phải là vào làm < nghỉ trưa từ < nghỉ trưa đến < tan làm.")
                        .font(.footnote)
                        .foregroundColor(.red)
                } else if profile.days.isEmpty {
                    Text("Chọn ít nhất một ngày làm việc.")
                        .font(.footnote)
                        .foregroundColor(.red)
                }
                Button {
                    Haptics.tap()
                    preview = OfficeRoutineGenerator.generate(from: profile)
                } label: {
                    Text("Tạo lịch")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .disabled(!canGenerate)
                .accessibilityIdentifier("officeGenerateFormButton")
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
                        Text(r.displayTitle)
                            .lineLimit(2)
                        Spacer(minLength: 4)
                        DatePicker("", selection: previewTimeBinding(r.id), displayedComponents: .hourAndMinute)
                            .labelsHidden()
                        Button {
                            Haptics.tap()
                            preview?.removeAll { $0.id == r.id }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Bỏ \(r.title)")
                    }
                }
            } header: {
                Text("Xem trước · sửa giờ hoặc bỏ bớt tuỳ ông")
            } footer: {
                if items.isEmpty {
                    Text("Bỏ hết rồi. Quay lại tạo lịch khác nhé.")
                }
            }
            Section {
                Button {
                    save(items)
                } label: {
                    Text("Thêm \(items.count) nhắc nhở")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .disabled(items.isEmpty)
                .accessibilityIdentifier("officeSaveListButton")
                Button {
                    Haptics.tap()
                    preview = nil
                } label: {
                    Text("← Sửa lại giờ").frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("officeBackButton")
            }
        }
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
