import SwiftUI

struct CustomSoundsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var soundStore: CustomSoundStore
    @EnvironmentObject private var audioPlayer: AudioPreviewPlayer

    @State private var showRecorder = false
    @State private var showImporter = false
    @State private var renaming: CustomSound?
    @State private var renameText = ""

    var body: some View {
        List {
            Section {
                if soundStore.sounds.isEmpty {
                    Text("Chưa có âm thanh nào. Ghi âm giọng mình hoặc nhập từ Files đi.")
                        .foregroundColor(.secondary)
                }
                ForEach(soundStore.sounds) { sound in
                    row(sound)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                Haptics.warning()
                                if audioPlayer.playingID == sound.id.uuidString { audioPlayer.stop() }
                                model.deleteSound(id: sound.id)
                            } label: {
                                Label("Xoá", systemImage: "trash")
                            }
                            Button {
                                renameText = sound.name
                                renaming = sound
                            } label: {
                                Label("Đổi tên", systemImage: "pencil")
                            }
                            .tint(.blue)
                        }
                }
            }

            Section {
                Button {
                    showRecorder = true
                } label: {
                    Label("🎙️ Ghi âm", systemImage: "mic")
                }
                Button {
                    showImporter = true
                } label: {
                    Label("📁 Nhập từ Files", systemImage: "folder")
                }
            } footer: {
                Text("Âm thanh được cắt còn 10 giây và chỉ lưu trên máy.")
            }
        }
        .navigationTitle("Âm thanh của bạn")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRecorder) {
            RecordSoundView { _ in Haptics.success() }
        }
        .soundImporter(isPresented: $showImporter) { _ in Haptics.success() }
        .alert("Đổi tên", isPresented: renameBinding) {
            TextField("Tên âm thanh", text: $renameText)
            Button("Lưu") {
                let name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                if let sound = renaming, !name.isEmpty {
                    soundStore.rename(id: sound.id, to: name)
                }
                renaming = nil
            }
            Button("Huỷ", role: .cancel) { renaming = nil }
        }
        .onDisappear { audioPlayer.stop() }
    }

    private var renameBinding: Binding<Bool> {
        Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })
    }

    private func row(_ sound: CustomSound) -> some View {
        let id = sound.id.uuidString
        let isPlaying = audioPlayer.playingID == id
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(sound.name).font(.headline)
                Text(SoundFormat.duration(sound.duration))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button {
                if isPlaying {
                    audioPlayer.stop()
                } else {
                    Haptics.tap()
                    audioPlayer.play(fileName: sound.fileName, id: id)
                }
            } label: {
                Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title2)
                    .foregroundColor(Theme.accent)
            }
            .buttonStyle(.borderless)
        }
    }
}
