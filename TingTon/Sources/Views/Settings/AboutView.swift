import SwiftUI

struct AboutView: View {
    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        List {
            Section {
                LabeledContent("Phiên bản", value: versionText)
            }
            Section {
                Text("Tíng Ton không bảo bạn phải sống thế nào. Nó chỉ nhắc những thứ bạn muốn nhớ.")
            } header: {
                Text("Triết lý")
            }
            Section {
                Text("Giọng đọc mặc định được tạo bằng VieNeu-TTS (Apache-2.0).")
                Text("Làm bằng SwiftUI, không dùng thư viện bên thứ ba.")
            } header: {
                Text("Ghi công")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Giới thiệu")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PrivacyView: View {
    var body: some View {
        List {
            Section {
                Text("Không tài khoản.")
                Text("Không dùng internet.")
                Text("Không phân tích, không quảng cáo.")
            } footer: {
                Text("Nhắc nhở, âm thanh và cài đặt chỉ nằm trên máy của bạn và ở lại đó. Micro chỉ dùng khi bạn tự ghi âm. Lịch chỉ được đọc khi bạn bật Tự im khi đang họp.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Quyền riêng tư")
        .navigationBarTitleDisplayMode(.inline)
    }
}
