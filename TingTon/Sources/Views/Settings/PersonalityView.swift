import SwiftUI

struct PersonalityView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore
    @EnvironmentObject private var audioPlayer: AudioPreviewPlayer

    private var categories: [VoiceCategory] { VoiceCategory.presets + [.generic] }

    var body: some View {
        List {
            Section {
                ForEach(Personality.allCases) { personality in
                    personalityRow(personality)
                }
            } header: {
                Text("Tính cách")
            } footer: {
                Text("Các giọng khác đang được luyện thoại.")
            }

            ForEach(categories) { category in
                Section {
                    ForEach(model.voicePack.lines(for: category)) { line in
                        lineRow(line)
                    }
                } header: {
                    Text(category.defaultTitle)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Giọng nói")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { audioPlayer.stop() }
    }

    private func personalityRow(_ personality: Personality) -> some View {
        let selected = settingsStore.settings.personality == personality
        return Button {
            guard personality.isAvailable else { return }
            Haptics.tap()
            model.updateSettings { $0.personality = personality }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(personality.name)
                    Text(personality.tagline)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Spacer()
                if !personality.isAvailable {
                    Text("Sắp có").foregroundColor(.secondary)
                } else if selected {
                    Image(systemName: "checkmark").foregroundColor(.accentColor)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundColor(personality.isAvailable ? .primary : .secondary)
        .disabled(!personality.isAvailable)
    }

    private func lineRow(_ line: VoiceLine) -> some View {
        let isPlaying = audioPlayer.playingID == line.id
        return HStack(spacing: 12) {
            Text(line.text).font(.body)
            Spacer()
            if let file = line.audioFile {
                Button {
                    if isPlaying {
                        audioPlayer.stop()
                    } else {
                        Haptics.tap()
                        audioPlayer.play(fileName: file, id: line.id)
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
}
