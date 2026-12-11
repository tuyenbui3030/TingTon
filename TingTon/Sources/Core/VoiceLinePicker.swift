import Foundation

struct VoiceLinePicker {
    /// category raw → recent ids (oldest first)
    var recent: [String: [String]]
    var historySize: Int

    init(recent: [String: [String]] = [:], historySize: Int = 3) {
        self.recent = recent
        self.historySize = historySize
    }

    /// Random line not among the last min(historySize, lines.count - 1) picked ids of that category;
    /// records the pick. nil only if `lines` is empty.
    mutating func pick<R: RandomNumberGenerator>(from lines: [VoiceLine],
                                                 category: VoiceCategory,
                                                 using rng: inout R) -> VoiceLine? {
        guard !lines.isEmpty else { return nil }
        let history = recent[category.rawValue] ?? []
        let avoidCount = max(0, min(historySize, lines.count - 1))
        let avoid = Set(history.suffix(avoidCount))
        var candidates = lines.filter { !avoid.contains($0.id) }
        if candidates.isEmpty { candidates = lines }
        guard let chosen = candidates.randomElement(using: &rng) else { return nil }
        record(lineID: chosen.id, category: category)
        return chosen
    }

    mutating func pick(from lines: [VoiceLine], category: VoiceCategory) -> VoiceLine? {
        var rng = SystemRandomNumberGenerator()
        return pick(from: lines, category: category, using: &rng)
    }

    /// Used when a delivered notification is observed. Keeps at most `historySize` ids.
    mutating func record(lineID: String, category: VoiceCategory) {
        var ids = recent[category.rawValue] ?? []
        ids.append(lineID)
        let keep = max(0, historySize)
        if ids.count > keep {
            ids = Array(ids.suffix(keep))
        }
        recent[category.rawValue] = ids
    }
}
