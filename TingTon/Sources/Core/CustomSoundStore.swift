import Combine
import Foundation

final class CustomSoundStore: ObservableObject {
    @Published private(set) var sounds: [CustomSound] = []
    let soundsDirectory: URL
    private let file: JSONFileStore<[CustomSound]>

    /// `fileURL == nil` = in-memory metadata. `soundsDirectory` is created when missing.
    init(fileURL: URL?, soundsDirectory: URL) {
        self.soundsDirectory = soundsDirectory
        self.file = JSONFileStore<[CustomSound]>(url: fileURL)
        try? FileManager.default.createDirectory(at: soundsDirectory, withIntermediateDirectories: true)
        self.sounds = file.load() ?? []
    }

    func add(_ sound: CustomSound) {
        sounds.append(sound)
        file.save(sounds)
    }

    /// Also removes the audio file.
    func delete(id: UUID) {
        guard let sound = sounds.first(where: { $0.id == id }) else { return }
        try? FileManager.default.removeItem(at: fileURL(for: sound))
        sounds.removeAll { $0.id == id }
        file.save(sounds)
    }

    func rename(id: UUID, to name: String) {
        guard let index = sounds.firstIndex(where: { $0.id == id }) else { return }
        sounds[index].name = name
        file.save(sounds)
    }

    func sound(id: UUID) -> CustomSound? {
        sounds.first { $0.id == id }
    }

    func fileURL(for sound: CustomSound) -> URL {
        soundsDirectory.appendingPathComponent(sound.fileName)
    }

    /// <Library>/Sounds — where `UNNotificationSound(named:)` looks. Created if missing.
    static func librarySoundsDirectory() -> URL {
        let fm = FileManager.default
        let library = fm.urls(for: .libraryDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let dir = library.appendingPathComponent("Sounds", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
}
