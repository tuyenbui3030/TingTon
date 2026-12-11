import SwiftUI

struct SoundPickerView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var soundStore: CustomSoundStore
    @EnvironmentObject private var audioPlayer: AudioPreviewPlayer

    @Binding var selection: ReminderSound
    let category: VoiceCategory

    @State private var showRecorder = false
    @State private var showImporter = false

    init(selection: Binding<ReminderSound>, category: VoiceCategory) {
        _selection = selection
        self.category = category
    }

    var body: some View {
        List {
            Section {
                selectRow(
                    title: "😏 Bạn thân — ngẫu nhiên",
                    subtitle: "Mỗi lần một câu khác nhau",
                    isSelected: selection == .voicePack,
                    onSelect: { selection = .voicePack },
                    playing: false,
                    onPlay: { model.preview(sound: .voicePack, category: category) }
                )
            } header: {
                Text("Giọng mặc định")
            }

            Section {
                ForEach(soundStore.sounds) { sound in
                    let id = sound.id.uuidString
                    selectRow(
                        title: sound.name,
                        subtitle: SoundFormat.duration(sound.duration),
                        isSelected: selection == .custom(id: sound.id),
                        onSelect: { selection = .custom(id: sound.id) },
                        playing: audioPlayer.playingID == id,
                        onPlay: {
                            if audioPlayer.playingID == id {
                                audioPlayer.stop()
                            } else {
                                audioPlayer.play(fileName: sound.fileName, id: id)
                            }
                        }
                    )
                }
                Button {
                    showRecorder = true
                } label: {
                    Text("🎙️ Ghi âm mới")
                }
                Button {
                    showImporter = true
                } label: {
                    Text("📁 Nhập từ Files")
                }
            } header: {
                Text("Âm thanh của bạn")
            }

            Section {
                selectRow(
                    title: "🔔 Âm mặc định iOS",
                    subtitle: nil,
                    isSelected: selection == .systemDefault,
                    onSelect: { selection = .systemDefault },
                    playing: false,
                    onPlay: nil
                )
            } header: {
                Text("Khác")
            }
        }
        .navigationTitle("Âm thanh")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRecorder) {
            RecordSoundView { sound in
                selection = .custom(id: sound.id)
            }
        }
        .soundImporter(isPresented: $showImporter) { sound in
            Haptics.success()
            selection = .custom(id: sound.id)
        }
        .onDisappear { audioPlayer.stop() }
    }

    private func selectRow(title: String,
                           subtitle: String?,
                           isSelected: Bool,
                           onSelect: @escaping () -> Void,
                           playing: Bool,
                           onPlay: (() -> Void)?) -> some View {
        HStack(spacing: 12) {
            Button {
                Haptics.tap()
                onSelect()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).foregroundColor(.primary)
                        if let subtitle {
                            Text(subtitle)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark")
                            .foregroundColor(Theme.accent)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let onPlay {
                Button {
                    onPlay()
                } label: {
                    Image(systemName: playing ? "stop.circle.fill" : "play.circle.fill")
                        .font(.title2)
                        .foregroundColor(Theme.accent)
                }
                .buttonStyle(.borderless)
            }
        }
    }
}
