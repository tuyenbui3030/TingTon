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
                    Text("Chưa có âm thanh nào.")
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
                        }
                        .contextMenu {
                            Button {
                                renameText = sound.name
                                renaming = sound
                            } label: {
                                Label("Đổi tên", systemImage: "pencil")
                            }
                        }
                }
            }

            Section {
                Button("Ghi âm mới…") { showRecorder = true }
                Button("Nhập từ Tệp…") { showImporter = true }
            } footer: {
                Text("Âm thanh được cắt còn 10 giây và chỉ lưu trên máy.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Âm thanh của bạn")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRecorder) {
            RecordSoundView { _ in Haptics.success() }
        }
        .soundImporter(isPresented: $showImporter) { _ in Haptics.success() }
        .alert("Đổi tên", isPresented: renameBinding) {
            TextField("Tên", text: $renameText)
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
            Text(sound.name)
            Spacer()
            Text(SoundFormat.duration(sound.duration))
                .foregroundColor(.secondary)
                .monospacedDigit()
            Button {
                if isPlaying {
                    audioPlayer.stop()
                } else {
                    Haptics.tap()
                    audioPlayer.play(fileName: sound.fileName, id: id)
                }
            } label: {
                Image(systemName: isPlaying ? "stop.circle" : "play.circle")
                    .font(.title2)
                    .foregroundColor(.accentColor)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(isPlaying ? "Dừng" : "Nghe")
        }
    }
}
