import SwiftUI

struct ReminderEditorView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    private let original: Reminder?

    @State private var title: String
    @State private var emoji: String
    @State private var category: VoiceCategory
    @State private var time: TimeOfDay
    @State private var repeatDraft: RecurrenceDraft
    @State private var mode: NotificationMode
    @State private var sound: ReminderSound
    @State private var enabled: Bool

    @State private var showEmojiPicker = false
    @State private var showDeleteConfirm = false

    init(reminder: Reminder?) {
        self.original = reminder
        if let r = reminder {
            _title = State(initialValue: r.title)
            _emoji = State(initialValue: r.emoji)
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
            _emoji = State(initialValue: "🔔")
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
                whatSection
                Section("Khi nào?") {
                    DatePicker("Giờ", selection: timeBinding($time), displayedComponents: .hourAndMinute)
                        .accessibilityIdentifier("timePicker")
                }
                Section("Lặp lại") {
                    RecurrenceEditor(draft: $repeatDraft)
                }
                Section("Âm thanh") {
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
                    Button {
                        Haptics.tap()
                        model.preview(sound: sound, category: category)
                    } label: {
                        Text("▶︎ Nghe thử")
                    }
                    .accessibilityIdentifier("previewButton")
                }
                Section {
                    Picker("Chế độ", selection: $mode) {
                        ForEach(NotificationMode.allCases) { m in
                            Text(m.emoji).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("modePicker")
                } header: {
                    Text("Chế độ")
                } footer: {
                    Text("\(mode.title) — \(mode.subtitle)")
                }
                if isEditing {
                    Section {
                        Toggle("Đang bật", isOn: $enabled)
                            .accessibilityIdentifier("enabledToggle")
                    }
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            Text("Xoá nhắc nhở").frame(maxWidth: .infinity)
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
            .confirmationDialog("Xoá thật hả?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("Xoá", role: .destructive) { delete() }
                    .accessibilityIdentifier("confirmDeleteButton")
                Button("Thôi", role: .cancel) {}
            }
            .sheet(isPresented: $showEmojiPicker) {
                EmojiPicker(selection: $emoji)
                    .presentationDetents([.medium])
            }
        }
    }

    private var whatSection: some View {
        Section("Nhắc gì?") {
            HStack(spacing: 10) {
                Button {
                    Haptics.tap()
                    showEmojiPicker = true
                } label: {
                    Text(emoji)
                        .font(.title2)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemFill)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Chọn emoji")
                .accessibilityIdentifier("emojiButton")
                TextField("Ví dụ: Uống thuốc", text: $title)
                    .accessibilityIdentifier("titleField")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(VoiceCategory.presets) { preset in
                        let on = category == preset
                        Button {
                            Haptics.tap()
                            category = preset
                            title = preset.defaultTitle
                            emoji = preset.emoji
                        } label: {
                            Text("\(preset.emoji) \(preset.defaultTitle)")
                                .font(.subheadline)
                                .foregroundColor(on ? .white : .primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(on ? Theme.accent : Color(.tertiarySystemFill)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("presetChip_\(preset.rawValue)")
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func save() {
        guard !trimmedTitle.isEmpty else { return }
        var r = original ?? Reminder(title: trimmedTitle, emoji: emoji, time: time)
        r.title = trimmedTitle
        r.emoji = emoji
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
