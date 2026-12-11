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

    private struct Feature: Identifiable {
        let symbol: String
        let title: String
        let body: String
        var id: String { symbol }
    }

    private let starters: [Starter] = [
        Starter(category: .water, time: TimeOfDay(hour: 10, minute: 0)),
        Starter(category: .walk, time: TimeOfDay(hour: 11, minute: 0)),
        Starter(category: .eyes, time: TimeOfDay(hour: 15, minute: 0)),
        Starter(category: .endWork, time: TimeOfDay(hour: 17, minute: 30))
    ]

    private let features: [Feature] = [
        Feature(symbol: "waveform", title: "Nhắc bằng giọng nói",
                body: "Đến giờ, tôi nói thẳng vào tai bạn. Ngắn, gọn, hơi cà khịa."),
        Feature(symbol: "bell.slash", title: "Biết lúc nào nên im",
                body: "Giờ yên tĩnh, đang họp, hay tạm im một lúc. Tôi tự biết điều."),
        Feature(symbol: "lock", title: "Riêng tư tuyệt đối",
                body: "Không tài khoản, không internet. Mọi thứ nằm trên máy của bạn.")
    ]

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if page == 0 { welcomePage } else { startersPage }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Button(action: primaryAction) {
                Text(page == 0 ? "Tiếp tục" : "Bật thông báo và bắt đầu")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 28)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isWorking)
            .accessibilityIdentifier(page == 0 ? "onboardingNextButton" : "onboardingStartButton")
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private var welcomePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Text("Chào mừng đến với Tíng Ton")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 56)
                    .padding(.bottom, 8)
                ForEach(features) { f in
                    HStack(alignment: .top, spacing: 16) {
                        Image(systemName: f.symbol)
                            .font(.system(size: 32))
                            .foregroundColor(.accentColor)
                            .frame(width: 44)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(f.title).font(.headline)
                            Text(f.body)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 28)
        }
    }

    private var startersPage: some View {
        VStack(spacing: 0) {
            Text("Bắt đầu với vài nhắc nhở")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .padding(.top, 56)
                .padding(.horizontal, 24)
            List {
                Section {
                    ForEach(starters) { s in
                        let on = selected.contains(s.category)
                        Button {
                            Haptics.tap()
                            if on { selected.remove(s.category) } else { selected.insert(s.category) }
                        } label: {
                            HStack {
                                Label {
                                    Text(s.category.defaultTitle).foregroundColor(.primary)
                                } icon: {
                                    Image(systemName: s.category.symbol)
                                        .foregroundColor(Theme.color(for: s.category))
                                }
                                Spacer()
                                Text(s.time.formatted)
                                    .monospacedDigit()
                                    .foregroundColor(.secondary)
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                                    .opacity(on ? 1 : 0)
                            }
                            .contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .accessibilityIdentifier("starter_\(s.category.rawValue)")
                    }
                } footer: {
                    Text("Có thể đổi bất cứ lúc nào. Office Mode nằm trong menu Thêm ở màn hình chính.")
                }
            }
            .listStyle(.insetGrouped)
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
