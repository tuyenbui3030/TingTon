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
            VStack(spacing: 24) {
                Spacer(minLength: 0)
                if recorder.permissionDenied {
                    deniedView
                } else {
                    recordButton
                    meter
                    Text(statusText)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    if recorder.lastRecordingURL != nil && !recorder.isRecording {
                        playbackAndName
                    }
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Ghi âm")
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

    private var canSave: Bool {
        recorder.lastRecordingURL != nil && !recorder.isRecording && !isSaving
    }

    private var statusText: String {
        if recorder.isRecording {
            return "Đang nghe… \(SoundFormat.duration(recorder.elapsed)) / \(Int(AudioRecorder.maxDuration)) giây"
        }
        if recorder.lastRecordingURL != nil {
            return "Xong rồi. Nghe lại rồi đặt tên nhé."
        }
        return "Bấm để ghi, tối đa \(Int(AudioRecorder.maxDuration)) giây."
    }

    // MARK: Pieces

    private var recordButton: some View {
        let progress = min(1, recorder.elapsed / AudioRecorder.maxDuration)
        return Button {
            toggleRecording()
        } label: {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                RoundedRectangle(cornerRadius: recorder.isRecording ? 8 : 40)
                    .fill(Theme.accent)
                    .frame(width: recorder.isRecording ? 40 : 80, height: recorder.isRecording ? 40 : 80)
            }
            .frame(width: 140, height: 140)
            .animation(.easeInOut(duration: 0.2), value: recorder.isRecording)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recorder.isRecording ? "Dừng ghi" : "Bắt đầu ghi")
    }

    private var meter: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.2))
                Capsule()
                    .fill(Theme.accent)
                    .frame(width: geo.size.width * CGFloat(max(0, min(1, recorder.isRecording ? recorder.level : 0))))
                    .animation(.linear(duration: 0.1), value: recorder.level)
            }
        }
        .frame(width: 200, height: 8)
    }

    private var playbackAndName: some View {
        VStack(spacing: 16) {
            let isPlaying = audioPlayer.playingID == playbackID
            Button {
                if isPlaying {
                    audioPlayer.stop()
                } else if let url = recorder.lastRecordingURL {
                    audioPlayer.play(url: url, id: playbackID)
                }
            } label: {
                Label(isPlaying ? "Dừng" : "Nghe lại", systemImage: isPlaying ? "stop.fill" : "play.fill")
            }
            .buttonStyle(.bordered)

            TextField("Giọng của tôi", text: $name)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var deniedView: some View {
        VStack(spacing: 12) {
            Text("🎙️").font(.system(size: 48))
            Text("Tôi chưa được nghe. Cho phép micro trong Cài đặt iOS thì mới ghi được nhé.")
                .multilineTextAlignment(.center)
            Button("Mở Cài đặt") { SettingsView.openSystemSettings() }
                .buttonStyle(.borderedProminent)
        }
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
