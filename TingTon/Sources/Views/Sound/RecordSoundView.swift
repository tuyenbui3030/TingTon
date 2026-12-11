import SwiftUI

struct RecordSoundView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var audioPlayer: AudioPreviewPlayer
    @Environment(\.dismiss) private var dismiss
    @StateObject private var recorder = AudioRecorder()

    let onSaved: (CustomSound) -> Void

    @State private var name = "Giọng của tôi"
    @State private var isSaving = false
    @State private var saved = false
    @State private var errorMessage: String?

    private let playbackID = "recording-preview"

    init(onSaved: @escaping (CustomSound) -> Void) {
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if recorder.permissionDenied {
                    deniedView
                } else {
                    recorderArea
                    if hasRecording {
                        Form {
                            Section {
                                playbackRow
                                TextField("Tên", text: $name)
                            }
                        }
                        .frame(maxHeight: 190)
                    } else {
                        Spacer(minLength: 0)
                    }
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Ghi âm mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { cancel() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") { save() }
                        .disabled(!canSave)
                }
            }
        }
        .interactiveDismissDisabled(recorder.isRecording)
        .onDisappear {
            if recorder.isRecording { recorder.stop() }
            audioPlayer.stop()
            if !saved { recorder.discard() }
        }
    }

    private var hasRecording: Bool {
        recorder.lastRecordingURL != nil && !recorder.isRecording
    }

    private var canSave: Bool {
        hasRecording && !isSaving
    }

    // MARK: Pieces

    private var recorderArea: some View {
        VStack(spacing: 20) {
            Text(timerText)
                .font(.system(size: 56, weight: .light))
                .monospacedDigit()
            ProgressView(value: Double(max(0, min(1, recorder.isRecording ? recorder.level : 0))))
                .tint(.red)
                .padding(.horizontal, 40)
            Text("Tối đa \(Int(AudioRecorder.maxDuration)) giây")
                .font(.footnote)
                .foregroundColor(.secondary)
            recordButton
        }
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity)
    }

    /// "0:03,2"
    private var timerText: String {
        let t = max(0, recorder.elapsed)
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        let tenths = Int((t - floor(t)) * 10)
        return String(format: "%d:%02d,%d", minutes, seconds, tenths)
    }

    private var recordButton: some View {
        Button {
            toggleRecording()
        } label: {
            ZStack {
                Circle()
                    .stroke(Color(.label), lineWidth: 3)
                    .frame(width: 72, height: 72)
                RoundedRectangle(cornerRadius: recorder.isRecording ? 6 : 28)
                    .fill(Color.red)
                    .frame(width: recorder.isRecording ? 28 : 56, height: recorder.isRecording ? 28 : 56)
            }
            .animation(.easeInOut(duration: 0.2), value: recorder.isRecording)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recorder.isRecording ? "Dừng ghi" : "Bắt đầu ghi")
    }

    private var playbackRow: some View {
        let isPlaying = audioPlayer.playingID == playbackID
        return Button {
            if isPlaying {
                audioPlayer.stop()
            } else if let url = recorder.lastRecordingURL {
                audioPlayer.play(url: url, id: playbackID)
            }
        } label: {
            Label(isPlaying ? "Dừng" : "Nghe lại", systemImage: isPlaying ? "stop.fill" : "play.fill")
        }
    }

    private var deniedView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "mic.slash")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("Chưa có quyền dùng micro")
                .font(.headline)
            Text("Cho phép micro trong Cài đặt của iOS để ghi âm.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Mở Cài đặt") { SettingsView.openSystemSettings() }
                .buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding()
    }

    // MARK: Actions

    private func toggleRecording() {
        errorMessage = nil
        audioPlayer.stop()
        if recorder.isRecording {
            Haptics.tap()
            recorder.stop()
        } else {
            recorder.discard()
            Task {
                let ok = await recorder.start()
                if ok { Haptics.tap() }
            }
        }
    }

    private func cancel() {
        if recorder.isRecording { recorder.stop() }
        recorder.discard()
        dismiss()
    }

    private func save() {
        guard let url = recorder.lastRecordingURL else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Giọng của tôi" : trimmed
        isSaving = true
        audioPlayer.stop()
        Task {
            do {
                let sound = try await model.saveRecording(at: url, name: finalName)
                saved = true
                Haptics.success()
                onSaved(sound)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }
}
