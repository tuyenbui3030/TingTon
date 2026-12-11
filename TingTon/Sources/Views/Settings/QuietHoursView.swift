import SwiftUI

struct QuietHoursView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore

    @State private var editing: QuietWindow?

    private var windows: [QuietWindow] { settingsStore.settings.quietWindows }

    var body: some View {
        List {
            Section {
                if windows.isEmpty {
                    Text("Chưa có khoảng yên tĩnh nào. Ban đêm tôi vẫn kêu đấy nhé.")
                        .foregroundColor(.secondary)
                }
                ForEach(windows) { window in
                    HStack {
                        Button {
                            editing = window
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(window.displayName).font(.headline)
                                Text(window.enabled ? "Đang bật" : "Đang tắt")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        Toggle("", isOn: enabledBinding(for: window))
                            .labelsHidden()
                    }
                }
                .onDelete { offsets in
                    Haptics.warning()
                    let ids = offsets.map { windows[$0].id }
                    model.updateSettings { s in s.quietWindows.removeAll { ids.contains($0.id) } }
                }
                Button {
                    Haptics.tap()
                    add(start: TimeOfDay(hour: 22, minute: 0), end: TimeOfDay(hour: 8, minute: 0))
                } label: {
                    Label("＋ Thêm khoảng yên tĩnh", systemImage: "plus.circle")
                }
            } header: {
                Text("Các khoảng")
            }

            Section {
                Button("🌙 22:00–08:00") {
                    add(start: TimeOfDay(hour: 22, minute: 0), end: TimeOfDay(hour: 8, minute: 0))
                }
                Button("🧠 09:00–11:30 (deep work)") {
                    add(start: TimeOfDay(hour: 9, minute: 0), end: TimeOfDay(hour: 11, minute: 30))
                }
            } header: {
                Text("Gợi ý nhanh")
            }

            Section {
                Picker("Khi trúng giờ yên tĩnh", selection: policyBinding) {
                    ForEach(QuietHoursPolicy.allCases) { policy in
                        Text(policy.title).tag(policy)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Khi trúng giờ yên tĩnh")
            } footer: {
                Text("Nhắc nhở rơi vào khoảng này sẽ không kêu. Có thể qua đêm, ví dụ 22:00 – 08:00.")
            }
        }
        .navigationTitle("Giờ yên tĩnh")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { window in
            QuietWindowEditor(window: window) { updated in
                model.updateSettings { s in
                    if let i = s.quietWindows.firstIndex(where: { $0.id == updated.id }) {
                        s.quietWindows[i] = updated
                    }
                }
            }
        }
    }

    private func add(start: TimeOfDay, end: TimeOfDay) {
        let window = QuietWindow(start: start, end: end)
        model.updateSettings { $0.quietWindows.append(window) }
    }

    private func enabledBinding(for window: QuietWindow) -> Binding<Bool> {
        Binding(
            get: { windows.first(where: { $0.id == window.id })?.enabled ?? window.enabled },
            set: { newValue in
                Haptics.tap()
                model.updateSettings { s in
                    if let i = s.quietWindows.firstIndex(where: { $0.id == window.id }) {
                        s.quietWindows[i].enabled = newValue
                    }
                }
            }
        )
    }

    private var policyBinding: Binding<QuietHoursPolicy> {
        Binding(
            get: { settingsStore.settings.quietPolicy },
            set: { newValue in
                Haptics.tap()
                model.updateSettings { $0.quietPolicy = newValue }
            }
        )
    }
}

private struct QuietWindowEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var window: QuietWindow
    let onSave: (QuietWindow) -> Void

    init(window: QuietWindow, onSave: @escaping (QuietWindow) -> Void) {
        _window = State(initialValue: window)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Từ", selection: dateBinding(\.start), displayedComponents: .hourAndMinute)
                DatePicker("Đến", selection: dateBinding(\.end), displayedComponents: .hourAndMinute)
                Toggle("Đang bật", isOn: $window.enabled)
            }
            .navigationTitle(window.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        Haptics.success()
                        onSave(window)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func dateBinding(_ keyPath: WritableKeyPath<QuietWindow, TimeOfDay>) -> Binding<Date> {
        Binding(
            get: { window[keyPath: keyPath].date(on: Date()) },
            set: { window[keyPath: keyPath] = TimeOfDay(date: $0) }
        )
    }
}
