import Foundation

struct VoiceLine: Codable, Hashable, Identifiable {
    let id: String            // e.g. "water_01"
    let text: String          // "Tíng ton! Người ơi, uống nước đi."
    let audioFile: String?    // bundle resource file name incl. extension; nil = text only
}

struct VoicePack: Codable {
    let personality: Personality
    let version: Int
    let lines: [String: [VoiceLine]]      // key = VoiceCategory.rawValue

    /// Lines of the category; falls back to "generic", then to the built-in lines.
    func lines(for category: VoiceCategory) -> [VoiceLine] {
        if let l = lines[category.rawValue], !l.isEmpty { return l }
        if let g = lines[VoiceCategory.generic.rawValue], !g.isEmpty { return g }
        let fb = VoicePack.builtinFallback.lines
        return fb[category.rawValue] ?? fb[VoiceCategory.generic.rawValue] ?? []
    }

    /// Reads "VoicePack_<rawValue>.json" from the bundle root; if missing/invalid → friend's file;
    /// if that fails too → `builtinFallback`.
    static func load(_ personality: Personality, bundle: Bundle = .main) -> VoicePack {
        if let pack = read(personality, bundle: bundle) { return pack }
        if personality != .friend, let pack = read(.friend, bundle: bundle) { return pack }
        return builtinFallback
    }

    private static func read(_ personality: Personality, bundle: Bundle) -> VoicePack? {
        guard let url = bundle.url(forResource: "VoicePack_\(personality.rawValue)", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pack = try? JSONDecoder().decode(VoicePack.self, from: data) else {
            return nil
        }
        return pack
    }

    /// Small hard-coded text-only pack.
    static let builtinFallback: VoicePack = VoicePack(
        personality: .friend,
        version: 0,
        lines: [
            "water": [
                fbLine("fb_water_01", "Tíng ton! Người ơi, uống nước đi."),
                fbLine("fb_water_02", "Tíng ton! Cơ thể ông đang xin nước kìa."),
                fbLine("fb_water_03", "Tíng ton! Uống miếng nước, deadline không chạy đâu.")
            ],
            "walk": [
                fbLine("fb_walk_01", "Tíng ton! Đứng dậy đi, ghế không cần ông ngồi mãi."),
                fbLine("fb_walk_02", "Tíng ton! Đi bộ chút đi, chân ông còn hoạt động mà."),
                fbLine("fb_walk_03", "Tíng ton! Đứng lên đi vài bước, tôi canh bug giùm.")
            ],
            "eyes": [
                fbLine("fb_eyes_01", "Tíng ton! Nhìn xa 20 giây đi, màn hình không giận đâu."),
                fbLine("fb_eyes_02", "Tíng ton! Cho mắt nghỉ chút, nó làm việc nhiều rồi."),
                fbLine("fb_eyes_03", "Tíng ton! Chớp mắt đi người ơi.")
            ],
            "stretch": [
                fbLine("fb_stretch_01", "Tíng ton! Vươn vai cái nào, lưng ông đang biểu tình."),
                fbLine("fb_stretch_02", "Tíng ton! Giãn cơ đi, cổ ông kêu rắc rắc rồi."),
                fbLine("fb_stretch_03", "Tíng ton! Duỗi người chút, ngồi hoài thành tượng bây giờ.")
            ],
            "breakTime": [
                fbLine("fb_break_01", "Tíng ton! Giải lao thôi, cà phê đang đợi."),
                fbLine("fb_break_02", "Tíng ton! Nghỉ năm phút, code vẫn ở đó."),
                fbLine("fb_break_03", "Tíng ton! Ra pha ly gì đó đi.")
            ],
            "startWork": [
                fbLine("fb_start_01", "Tíng ton! Vào việc thôi, chào ngày mới."),
                fbLine("fb_start_02", "Tíng ton! Mở máy lên, ngày dài đang chờ."),
                fbLine("fb_start_03", "Tíng ton! Bắt đầu thôi, email không tự trả lời đâu.")
            ],
            "lunch": [
                fbLine("fb_lunch_01", "Tíng ton! Trưa rồi, ăn đi người ơi."),
                fbLine("fb_lunch_02", "Tíng ton! Bỏ máy xuống, đi ăn trưa."),
                fbLine("fb_lunch_03", "Tíng ton! Đói là hết nghĩ ra code đó.")
            ],
            "endWork": [
                fbLine("fb_end_01", "Tíng ton! Tan làm rồi, về thôi."),
                fbLine("fb_end_02", "Tíng ton! Đóng laptop lại, mai tính tiếp."),
                fbLine("fb_end_03", "Tíng ton! Hết giờ rồi, ông không phải máy chủ.")
            ],
            "generic": [
                fbLine("fb_generic_01", "Tíng ton! Có việc cần nhớ nè."),
                fbLine("fb_generic_02", "Tíng ton! Người ơi, tới giờ rồi."),
                fbLine("fb_generic_03", "Tíng ton! Nhắc nè, đừng quên nha.")
            ]
        ]
    )
}

private func fbLine(_ id: String, _ text: String) -> VoiceLine {
    VoiceLine(id: id, text: text, audioFile: nil)
}
