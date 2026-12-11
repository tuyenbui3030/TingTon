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
                VStack(spacing: 8) {
                    Text("🛎️").font(.system(size: 56))
                    Text("Tíng Ton").font(.title.bold())
                    Text("Phiên bản \(versionText)")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            Section {
                Text("“App không bảo người dùng phải sống thế nào. App chỉ nhắc họ những thứ họ muốn nhớ.”")
                    .italic()
            } header: {
                Text("Triết lý")
            }
            Section {
                Text("Không tài khoản. Không internet. Không phân tích. Dữ liệu ở trên máy của bạn và ở lại đó.")
            } header: {
                Text("Quyền riêng tư")
            }
            Section {
                Text("Giọng đọc mặc định tạo bằng VieNeu-TTS (Apache-2.0).")
                Text("Làm bằng SwiftUI, không thư viện bên thứ ba.")
            } header: {
                Text("Ghi công")
            }
        }
        .navigationTitle("Giới thiệu")
        .navigationBarTitleDisplayMode(.inline)
    }
}
