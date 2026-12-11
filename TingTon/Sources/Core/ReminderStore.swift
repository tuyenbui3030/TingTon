import Combine
import Foundation

final class ReminderStore: ObservableObject {
    /// Insertion order.
    @Published private(set) var reminders: [Reminder] = []
    private let file: JSONFileStore<[Reminder]>

    /// nil = in-memory only.
    init(fileURL: URL?) {
        self.file = JSONFileStore<[Reminder]>(url: fileURL)
        self.reminders = file.load() ?? []
    }

    func add(_ reminder: Reminder) {
        reminders.append(reminder)
        persist()
    }

    func add(contentsOf newReminders: [Reminder]) {
        guard !newReminders.isEmpty else { return }
        reminders.append(contentsOf: newReminders)
        persist()
    }

    /// Matched by id; no-op if missing.
    func update(_ reminder: Reminder) {
        guard let index = reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        reminders[index] = reminder
        persist()
    }

    func delete(id: UUID) {
        let before = reminders.count
        reminders.removeAll { $0.id == id }
        if reminders.count != before { persist() }
    }

    func setEnabled(_ enabled: Bool, id: UUID) {
        guard let index = reminders.firstIndex(where: { $0.id == id }) else { return }
        reminders[index].enabled = enabled
        persist()
    }

    func replaceAll(_ newReminders: [Reminder]) {
        reminders = newReminders
        persist()
    }

    func reminder(id: UUID) -> Reminder? {
        reminders.first { $0.id == id }
    }

    /// By time, then title.
    var sortedByTime: [Reminder] {
        reminders.sorted { a, b in
            if a.time != b.time { return a.time < b.time }
            return a.title < b.title
        }
    }

    private func persist() {
        file.save(reminders)
    }
}
