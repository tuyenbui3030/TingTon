import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel

    @State private var page = 0
    @State private var selected: Set<VoiceCategory> = [.water, .walk]
    @State private var isWorking = false

    private struct Starter: Identifiable {
        let category: VoiceCategory
        let time: TimeOfDay
        var id: String { category.rawValue }
    }

    private let starters: [Starter] = [
        Starter(category: .water, time: TimeOfDay(hour: 10, minute: 0)),
        Starter(category: .walk, time: TimeOfDay(hour: 11, minute: 0)),
        Starter(category: .eyes, time: TimeOfDay(hour: 15, minute: 0)),
        Starter(category: .endWork, time: TimeOfDay(hour: 17, minute: 30))
    ]

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if page == 0 { welcomePage } else { startersPage }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)

            HStack(spacing: 6) {
                ForEach(0..<2, id: \.self) { i in
                    Circle()
                        .fill(i == page ? Theme.accent : Color(.tertiaryLabel))
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.bottom, 12)

            Button(action: primaryAction) {
                Text(page == 0 ? "Tiếp nào" : "Bật thông báo & bắt đầu")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isWorking)
            .accessibilityIdentifier(page == 0 ? "onboardingNextButton" : "onboardingStartButton")
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .animation(.easeInOut(duration: 0.25), value: page)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private var welcomePage: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Tíng ton! 🛎️")
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.top, 48)
                Text("“App không bảo người dùng phải sống thế nào. App chỉ nhắc họ những thứ họ muốn nhớ.”")
                    .font(.title3)
                    .italic()
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                VStack(alignment: .leading, spacing: 14) {
                    bullet("🙅", "Không tài khoản")
                    bullet("📵", "Không internet")
                    bullet("📱", "Dữ liệu ở trên máy")
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: Theme.cornerRadius).fill(Theme.card))
            }
            .padding(.horizontal, 24)
        }
    }

    private func bullet(_ emoji: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Text(emoji).font(.title2)
            Text(text).font(.headline)
        }
    }

    private var startersPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Nhắc gì trước đây?")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .padding(.top, 40)
                Text("Chọn vài cái cho có vốn. Thêm, sửa, xoá lúc nào cũng được.")
                    .foregroundColor(.secondary)
                VStack(spacing: 10) {
                    ForEach(starters) { s in
                        let on = selected.contains(s.category)
                        Button {
                            Haptics.tap()
                            if on { selected.remove(s.category) } else { selected.insert(s.category) }
                        } label: {
                            HStack(spacing: 12) {
                                Text(s.category.emoji).font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.category.defaultTitle).font(.headline)
                                    Text("\(s.time.formatted) · T2–T6")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundColor(on ? Theme.accent : Color(.tertiaryLabel))
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                                    .fill(on ? Theme.accent.opacity(0.12) : Theme.card)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("starter_\(s.category.rawValue)")
                    }
                }
                Text("🧑‍💻 Dân văn phòng? Trong app có Office Mode — tạo cả lịch nhắc trong vài giây.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 24)
        }
    }

    private func primaryAction() {
        Haptics.tap()
        if page == 0 {
            page = 1
            return
        }
        isWorking = true
        let reminders = starters
            .filter { selected.contains($0.category) }
            .map { Reminder.preset($0.category, time: $0.time) }
        Task {
            await model.completeOnboarding(with: reminders)
            Haptics.success()
            isWorking = false
        }
    }
}
