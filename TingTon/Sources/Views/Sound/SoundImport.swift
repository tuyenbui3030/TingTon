import SwiftUI
import UniformTypeIdentifiers

enum SoundFormat {
    /// "4,2 giây"
    static func duration(_ seconds: TimeInterval) -> String {
        let text = String(format: "%.1f", seconds).replacingOccurrences(of: ".", with: ",")
        return "\(text) giây"
    }
}

/// Files importer → name prompt → `AppModel.importSound`. Shared by CustomSoundsView and SoundPickerView.
private struct SoundImportModifier: ViewModifier {
    @EnvironmentObject private var model: AppModel
    @Binding var isPresented: Bool
    let onImported: (CustomSound) -> Void

    @State private var pendingURL: URL?
    @State private var name = ""
    @State private var showNamePrompt = false
    @State private var errorMessage = ""
    @State private var showError = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPresented, allowedContentTypes: [.audio]) { result in
                switch result {
                case .success(let url):
                    pendingURL = url
                    name = url.deletingPathExtension().lastPathComponent
                    showNamePrompt = true
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
            .alert("Đặt tên cho âm thanh", isPresented: $showNamePrompt) {
                TextField("Tên", text: $name)
                Button("Nhập") { performImport() }
                Button("Huỷ", role: .cancel) { pendingURL = nil }
            }
            .alert("Không nhập được", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
    }

    private func performImport() {
        guard let url = pendingURL else { return }
        pendingURL = nil
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Âm thanh mới" : trimmed
        Task {
            do {
                let sound = try await model.importSound(from: url, name: finalName)
                onImported(sound)
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }
}

extension View {
    func soundImporter(isPresented: Binding<Bool>, onImported: @escaping (CustomSound) -> Void) -> some View {
        modifier(SoundImportModifier(isPresented: isPresented, onImported: onImported))
    }
}
