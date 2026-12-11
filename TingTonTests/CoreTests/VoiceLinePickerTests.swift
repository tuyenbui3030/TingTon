import XCTest
@testable import TingTon

final class VoiceLinePickerTests: XCTestCase {
    private func lines(_ n: Int) -> [VoiceLine] {
        (1...n).map { VoiceLine(id: "w\($0)", text: "t\($0)", audioFile: nil) }
    }

    func testNoImmediateRepeatOver1000Picks() {
        var picker = VoiceLinePicker()
        var rng = SplitMix64(seed: 1)
        let l = lines(2)
        var previous: String?
        for _ in 0..<1000 {
            let id = picker.pick(from: l, category: .water, using: &rng)!.id
            XCTAssertNotEqual(id, previous)
            previous = id
        }
    }

    func testNoRepeatWithinHistoryWindow() {
        var picker = VoiceLinePicker(historySize: 3)
        var rng = SplitMix64(seed: 7)
        let l = lines(5)
        var ids: [String] = []
        for _ in 0..<500 {
            ids.append(picker.pick(from: l, category: .water, using: &rng)!.id)
        }
        for i in 0..<(ids.count - 3) {
            XCTAssertEqual(Set(ids[i...(i + 3)]).count, 4, "repeat within 4 consecutive picks at \(i)")
        }
    }

    func testSingleLineAlwaysReturned() {
        var picker = VoiceLinePicker()
        var rng = SplitMix64(seed: 3)
        let l = lines(1)
        for _ in 0..<20 {
            XCTAssertEqual(picker.pick(from: l, category: .walk, using: &rng)?.id, "w1")
        }
    }

    func testEmptyReturnsNil() {
        var picker = VoiceLinePicker()
        var rng = SplitMix64(seed: 3)
        XCTAssertNil(picker.pick(from: [], category: .walk, using: &rng))
        XCTAssertNil(picker.pick(from: [], category: .walk))
    }

    func testHistoryPersistedViaRecentAndCapped() {
        var picker = VoiceLinePicker(historySize: 3)
        var rng = SplitMix64(seed: 9)
        let l = lines(6)
        var picked: [String] = []
        for _ in 0..<10 { picked.append(picker.pick(from: l, category: .water, using: &rng)!.id) }
        XCTAssertEqual(picker.recent["water"], Array(picked.suffix(3)))
        XCTAssertNil(picker.recent["walk"])

        // A new picker restored from `recent` continues without repeating the last 3.
        var restored = VoiceLinePicker(recent: picker.recent, historySize: 3)
        let next = restored.pick(from: l, category: .water, using: &rng)!.id
        XCTAssertFalse(picked.suffix(3).contains(next))
    }

    func testRecordAffectsNextPick() {
        var picker = VoiceLinePicker(historySize: 3)
        picker.record(lineID: "w1", category: .water)
        var rng = SplitMix64(seed: 5)
        let l = lines(2)
        for _ in 0..<1 {
            XCTAssertEqual(picker.pick(from: l, category: .water, using: &rng)?.id, "w2")
        }
        // categories are independent
        var other = VoiceLinePicker()
        other.record(lineID: "w1", category: .walk)
        XCTAssertNil(other.recent["water"])
    }

    func testRecordKeepsAtMostHistorySize() {
        var picker = VoiceLinePicker(historySize: 2)
        for i in 1...5 { picker.record(lineID: "x\(i)", category: .eyes) }
        XCTAssertEqual(picker.recent["eyes"], ["x4", "x5"])
    }

    func testSeededDeterminism() {
        let l = lines(8)
        func sequence() -> [String] {
            var picker = VoiceLinePicker()
            var rng = SplitMix64(seed: 123)
            return (0..<30).map { _ in picker.pick(from: l, category: .water, using: &rng)!.id }
        }
        XCTAssertEqual(sequence(), sequence())
    }
}
