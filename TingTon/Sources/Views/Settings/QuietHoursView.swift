import SwiftUI

struct QuietHoursView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore

    @State private var editing: QuietWindow?

    private var windows: [QuietWindow] { settingsStore.settings.quietWindows }

    var body: some View {
        List {
            Section {
                ForEach(windows) { window in
                    HStack {
                        Button {
                            editing = window
                        } label: {
                            Text(window.displayName)
                                .monospacedDigit()
                                .foregroundColor(window.enabled ? .primary : .secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Toggle("", isOn: enabledBinding(for: window))
                            .labelsHidden()
                    }
                }
                .onDelete { offsets in
                    Haptics.warning()
                    let ids = offsets.map { windows[$0].id }
                    model.updateSettings { s in s.quietWindows.removeAll { ids.contains($0.id) } }
                }
                Button("Thêm khoảng thời gian") {
                    Haptics.tap()
                    add(start: TimeOfDay(hour: 22, minute: 0), end: TimeOfDay(hour: 8, minute: 0))
                }
            } footer: {
                if windows.isEmpty {
                    Text("Chưa có khoảng yên tĩnh nào.")
                }
            }

            Section {
                Button("Thêm 22:00 – 08:00 (ban đêm)") {
                    add(start: TimeOfDay(hour: 22, minute: 0), end: TimeOfDay(hour: 8, minute: 0))
                }
                Button("Thêm 09:00 – 11:30 (tập trung)") {
                    add(start: TimeOfDay(hour: 9, minute: 0), end: TimeOfDay(hour: 11, minute: 30))
                }
            }

            Section {
                Picker("Trong giờ yên tĩnh", selection: policyBinding) {
                    ForEach(QuietHoursPolicy.allCases) { policy in
                        Text(policy == .skip ? "Bỏ qua" : "Nhắc lặng lẽ").tag(policy)
                    }
                }
            } footer: {
                Text("Nhắc nhở rơi vào các khoảng này sẽ không phát âm thanh, hoặc bị bỏ qua. Khoảng thời gian có thể qua đêm, ví dụ 22:00 – 08:00.")
            }
        }
        .listStyle(.insetGrouped)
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
                Section {
                    DatePicker("Từ", selection: dateBinding(\.start), displayedComponents: .hourAndMinute)
                    DatePicker("Đến", selection: dateBinding(\.end), displayedComponents: .hourAndMinute)
                }
                Section {
                    Toggle("Đang bật", isOn: $window.enabled)
                }
            }
            .navigationTitle("Khoảng yên tĩnh")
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
