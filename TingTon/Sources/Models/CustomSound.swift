import Foundation

struct CustomSound: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var fileName: String        // file in Library/Sounds, e.g. "<uuid>.caf"
    var duration: TimeInterval
    var createdAt: Date

    init(id: UUID = UUID(), name: String, fileName: String, duration: TimeInterval, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.fileName = fileName
        self.duration = duration
        self.createdAt = createdAt
    }
}
