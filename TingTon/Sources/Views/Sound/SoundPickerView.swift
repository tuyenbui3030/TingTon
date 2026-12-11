import SwiftUI

/// iOS ringtone-picker style list: checkmark on the selected row; tapping selects and previews.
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
                selectRow(title: "Bạn thân – ngẫu nhiên", detail: nil, isSelected: selection == .voicePack) {
                    selection = .voicePack
                    model.preview(sound: .voicePack, category: category)
                }
            } header: {
                Text("Giọng mặc định")
            }

            Section {
                ForEach(soundStore.sounds) { sound in
                    selectRow(title: sound.name,
                              detail: SoundFormat.duration(sound.duration),
                              isSelected: selection == .custom(id: sound.id)) {
                        selection = .custom(id: sound.id)
                        audioPlayer.play(fileName: sound.fileName, id: sound.id.uuidString)
                    }
                }
                Button("Ghi âm mới…") { showRecorder = true }
                Button("Nhập từ Tệp…") { showImporter = true }
            } header: {
                Text("Âm thanh của bạn")
            }

            Section {
                selectRow(title: "Âm báo mặc định của iOS", detail: nil, isSelected: selection == .systemDefault) {
                    selection = .systemDefault
                    model.preview(sound: .systemDefault, category: category)
                }
            } header: {
                Text("Khác")
            }
        }
        .listStyle(.insetGrouped)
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
                           detail: String?,
                           isSelected: Bool,
                           onSelect: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            onSelect()
        } label: {
            HStack {
                Text(title).foregroundColor(.primary)
                Spacer()
                if let detail {
                    Text(detail)
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
                if isSelected {
                    Image(systemName: "checkmark").foregroundColor(.accentColor)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
