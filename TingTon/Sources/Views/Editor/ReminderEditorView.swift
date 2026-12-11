import SwiftUI

struct ReminderEditorView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    private let original: Reminder?

    @State private var title: String
    @State private var symbol: String
    @State private var category: VoiceCategory
    @State private var time: TimeOfDay
    @State private var repeatDraft: RecurrenceDraft
    @State private var mode: NotificationMode
    @State private var sound: ReminderSound
    @State private var enabled: Bool

    @State private var showDeleteConfirm = false

    init(reminder: Reminder?) {
        self.original = reminder
        if let r = reminder {
            _title = State(initialValue: r.title)
            _symbol = State(initialValue: r.symbol)
            _category = State(initialValue: r.category)
            _time = State(initialValue: r.time)
            _repeatDraft = State(initialValue: RecurrenceDraft(from: r.recurrence))
            _mode = State(initialValue: r.notificationMode)
            _sound = State(initialValue: r.sound)
            _enabled = State(initialValue: r.enabled)
        } else {
            let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
            var t = TimeOfDay(date: next)
            t.minute = 0
            _title = State(initialValue: "")
            _symbol = State(initialValue: "bell.fill")
            _category = State(initialValue: .generic)
            _time = State(initialValue: t)
            _repeatDraft = State(initialValue: RecurrenceDraft())
            _mode = State(initialValue: .voice)
            _sound = State(initialValue: .voicePack)
            _enabled = State(initialValue: true)
        }
    }

    private var isEditing: Bool { original != nil }
    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Giờ", selection: timeBinding($time), displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .center)
                        .accessibilityIdentifier("timePicker")
                }

                Section {
                    TextField("Tên", text: $title)
                        .accessibilityIdentifier("titleField")
                    NavigationLink {
                        RepeatPickerView(draft: $repeatDraft)
                    } label: {
                        HStack {
                            Text("Lặp lại")
                            Spacer()
                            Text(repeatDraft.recurrence.displayName)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .accessibilityIdentifier("repeatPicker")
                    NavigationLink {
                        SymbolPickerView(selection: $symbol)
                    } label: {
                        HStack {
                            Text("Biểu tượng")
                            Spacer()
                            Image(systemName: symbol)
                                .foregroundColor(Theme.color(for: category))
                        }
                    }
                    .accessibilityIdentifier("symbolRow")
                }

                Section {
                    NavigationLink {
                        SoundPickerView(selection: $sound, category: category)
                    } label: {
                        HStack {
                            Text("Âm thanh")
                            Spacer()
                            Text(model.soundName(for: sound))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .accessibilityIdentifier("soundRow")
                    Button("Nghe thử") {
                        Haptics.tap()
                        model.preview(sound: sound, category: category)
                    }
                    .accessibilityIdentifier("previewButton")
                }

                Section {
                    Picker("Chế độ", selection: $mode) {
                        ForEach(NotificationMode.allCases) { m in
                            Label(m.title, systemImage: m.symbol).tag(m)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("modePicker")
                } footer: {
                    Text(mode.subtitle)
                }

                if !isEditing {
                    Section("Mẫu có sẵn") {
                        ForEach(VoiceCategory.presets) { preset in
                            Button {
                                Haptics.tap()
                                category = preset
                                title = preset.defaultTitle
                                symbol = preset.symbol
                            } label: {
                                Label {
                                    Text(preset.defaultTitle).foregroundColor(.primary)
                                } icon: {
                                    Image(systemName: preset.symbol)
                                        .foregroundColor(Theme.color(for: preset))
                                }
                            }
                            .accessibilityIdentifier("presetChip_\(preset.rawValue)")
                        }
                    }
                }

                if isEditing {
                    Section {
                        Toggle("Đang bật", isOn: $enabled)
                            .accessibilityIdentifier("enabledToggle")
                    }
                    Section {
                        Button("Xoá nhắc nhở", role: .destructive) {
                            showDeleteConfirm = true
                        }
                        .accessibilityIdentifier("deleteButton")
                    }
                }
            }
            .navigationTitle(isEditing ? "Sửa nhắc nhở" : "Nhắc nhở mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                        .accessibilityIdentifier("cancelButton")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { save() }
                        .disabled(trimmedTitle.isEmpty)
                        .accessibilityIdentifier("saveButton")
                }
            }
            .confirmationDialog("Xoá nhắc nhở này?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Xoá", role: .destructive) { delete() }
                    .accessibilityIdentifier("confirmDeleteButton")
                Button("Huỷ", role: .cancel) {}
            }
        }
    }

    private func save() {
        guard !trimmedTitle.isEmpty else { return }
        var r = original ?? Reminder(title: trimmedTitle, symbol: symbol, category: category, time: time)
        r.title = trimmedTitle
        r.symbol = symbol
        r.category = category
        r.time = time
        r.recurrence = repeatDraft.recurrence
        r.notificationMode = mode
        r.sound = sound
        r.enabled = isEditing ? enabled : true
        Haptics.success()
        if isEditing {
            model.updateReminder(r)
        } else {
            model.addReminder(r)
        }
        dismiss()
    }

    private func delete() {
        guard let id = original?.id else { return }
        Haptics.warning()
        model.deleteReminder(id: id)
        dismiss()
    }
}
