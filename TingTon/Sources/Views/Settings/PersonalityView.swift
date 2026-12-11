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
                    personalityCard(personality)
                }
            } header: {
                Text("Chọn tính cách")
            } footer: {
                Text("Mấy giọng khác đang luyện thoại, sắp có.")
            }

            Section {
                ForEach(categories) { category in
                    DisclosureGroup {
                        ForEach(model.voicePack.lines(for: category)) { line in
                            lineRow(line)
                        }
                    } label: {
                        Text("\(category.emoji) \(category.defaultTitle)")
                    }
                }
            } header: {
                Text("Nghe thử từng câu")
            }
        }
        .navigationTitle("Giọng & tính cách")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { audioPlayer.stop() }
    }

    private func personalityCard(_ personality: Personality) -> some View {
        let selected = settingsStore.settings.personality == personality
        return Button {
            guard personality.isAvailable else { return }
            Haptics.tap()
            model.updateSettings { $0.personality = personality }
        } label: {
            HStack(spacing: 12) {
                Text(personality.emoji).font(.largeTitle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(personality.name).font(.headline)
                    Text(personality.tagline)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Spacer()
                if !personality.isAvailable {
                    Text("Sắp có")
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary.opacity(0.2)))
                } else if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Theme.accent)
                }
            }
            .contentShape(Rectangle())
            .opacity(personality.isAvailable ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!personality.isAvailable)
    }

    private func lineRow(_ line: VoiceLine) -> some View {
        let isPlaying = audioPlayer.playingID == line.id
        return HStack(spacing: 10) {
            Text(line.text).font(.subheadline)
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
                    Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                        .font(.title2)
                        .foregroundColor(Theme.accent)
                }
                .buttonStyle(.borderless)
            } else {
                Image(systemName: "speaker.slash")
                    .foregroundColor(.secondary)
            }
        }
    }
}
