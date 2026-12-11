import Foundation

/// Tiny Codable JSON file persistence (ISO-8601 dates, atomic writes). `url == nil` → in-memory only.
final class JSONFileStore<Value: Codable> {
    private let url: URL?

    init(url: URL?) {
        self.url = url
    }

    /// nil when there is no file, it is unreadable or corrupt.
    func load() -> Value? {
        guard let url = url,
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(Value.self, from: data)
    }

    /// Atomic write; errors are logged and ignored.
    func save(_ value: Value) {
        guard let url = url else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        do {
            let data = try encoder.encode(value)
            try data.write(to: url, options: .atomic)
        } catch {
            NSLog("TingTon: could not save %@: %@", url.lastPathComponent, String(describing: error))
        }
    }

    /// <Application Support>/<fileName>; creates the directory.
    static func applicationSupportURL(fileName: String) -> URL {
        let fm = FileManager.default
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        try? fm.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent(fileName)
    }
}
