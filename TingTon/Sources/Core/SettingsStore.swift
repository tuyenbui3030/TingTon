import Combine
import Foundation

final class SettingsStore: ObservableObject {
    @Published var settings: AppSettings {
        didSet { file.save(settings) }
    }
    private let file: JSONFileStore<AppSettings>

    /// nil = in-memory only.
    init(fileURL: URL?) {
        let file = JSONFileStore<AppSettings>(url: fileURL)
        self.file = file
        self.settings = file.load() ?? AppSettings()
    }
}
