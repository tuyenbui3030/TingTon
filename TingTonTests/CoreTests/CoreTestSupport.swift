import Foundation
@testable import TingTon

/// Shared fixtures: fixed Vietnam calendar and dates.
/// 2026-12-07 is a Monday (12-12 Saturday, 12-13 Sunday).
enum TestCal {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        return c
    }()

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        comps.timeZone = calendar.timeZone
        return calendar.date(from: comps)!
    }

    /// Monday 2026-12-07 at the given time.
    static func monday(_ hour: Int = 0, _ minute: Int = 0) -> Date {
        date(2026, 12, 7, hour, minute)
    }
}

/// Deterministic RNG for tests.
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

func tempFileURL(_ name: String = "test.json") -> URL {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("TingTonTests-\(UUID().uuidString)", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir.appendingPathComponent(name)
}
