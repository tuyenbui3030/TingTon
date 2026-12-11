import SwiftUI
import UIKit

struct PermissionCard: View {
    @EnvironmentObject private var model: AppModel
    let authorization: NotificationAuthorization

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(authorization == .denied ? "Thông báo đang tắt — tôi có nói cũng như không." : "Chưa bật thông báo. Không bật thì tôi tíng ton cho ai nghe?")
                .font(.subheadline.weight(.semibold))
            Button {
                Haptics.tap()
                if authorization == .denied {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } else {
                    Task { _ = await model.requestNotificationPermission() }
                }
            } label: {
                Text(authorization == .denied ? "Mở Cài đặt iOS" : "Bật thông báo")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("permissionButton")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: Theme.cornerRadius).fill(Theme.voice.opacity(0.14)))
    }
}
