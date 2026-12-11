import SwiftUI

struct NotificationsSettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        List {
            Section {
                LabeledContent("Trạng thái", value: model.authorization.statusText)
                switch model.authorization {
                case .notDetermined:
                    Button("Bật thông báo") {
                        Task { _ = await model.requestNotificationPermission() }
                    }
                case .denied:
                    Button("Mở Cài đặt") { SettingsView.openSystemSettings() }
                case .authorized:
                    EmptyView()
                }
                LabeledContent("Đã hẹn", value: "\(model.pendingCount) thông báo")
            } footer: {
                Text("iOS chỉ giữ tối đa 64 thông báo đã hẹn. Tíng Ton nạp lại lịch mỗi lần bạn mở app.")
            }

            Section {
                Button("Gửi thông báo thử") {
                    Haptics.tap()
                    model.sendTestNotification()
                }
                .disabled(model.authorization != .authorized)
            } footer: {
                Text("Thông báo thử sẽ đến sau 3 giây. Hãy khoá màn hình để nghe đúng như thật.")
            }

            Section {
                Text("Focus, Không làm phiền và công tắc im lặng của iPhone luôn được tôn trọng.")
                Text("Âm thanh thông báo dài tối đa 30 giây. Âm của bạn được cắt còn 10 giây.")
            } header: {
                Text("Lưu ý")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Thông báo")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.refreshAuthorization() }
    }
}
