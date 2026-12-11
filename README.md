# Tíng Ton (TingTon)

> "App không bảo người dùng phải sống thế nào. App chỉ nhắc họ những thứ họ muốn nhớ."
> *Delight > complexity. Customization > assumptions.*

A tiny, fully offline personal reminder app for iOS with a playful Vietnamese Gen-Z voice. You create reminders (**What → When → Repeat → Sound**), and they ring at the right time through local notifications with a short spoken voice line — a different one every time. No account, no backend, no analytics, no network.

_Screenshots: coming soon._

## Features

- **Core loop:** What → When → Repeat → Sound, plus a notification mode per reminder.
- **Voice lines:** a doorbell chime "tíng ton" plus a spoken sentence, pre-rendered offline and bundled with the app. Every scheduled occurrence gets its own randomly picked line; a picker avoids repeating the most recent lines of a category.
- **Modes:** 🔊 Voice (custom sound), 🔕 Silent (banner, no sound), 🫥 Quiet (delivered silently to Notification Center, screen does not light up).
- **Quiet Hours:** any number of windows (overnight allowed); reminders inside a window are downgraded to Quiet or skipped.
- **Silence 1 hour:** from Home, Settings, the notification action and an App Intent (Shortcuts / Siri / Spotlight).
- **Meeting awareness (opt-in):** read-only Calendar access; reminders overlapping a busy, non-all-day event are downgraded to Silent.
- **Custom sounds:** record (up to 10 s) or import from Files; converted to PCM `.caf` and stored on the device only.
- **Office Mode:** pick work hours, lunch break, days and activities (💧 🚶 👀 🧘 ☕) to generate a routine of normal reminders, previewed and editable before saving.
- **Personalities:** one voice pack per personality. The MVP ships 😏 *Bạn thân*; others show "Sắp có" (coming soon).
- **Native feel:** SwiftUI, grouped lists, SF Symbols, haptics, Dynamic Type, light and dark mode. All UI copy is Vietnamese.

## Usage

1. Open the app and go through onboarding (pick a few starter reminders, allow notifications).
2. Tap **＋** to add a reminder: what, when, repeat, sound, mode. Use **▶︎ Nghe thử** to preview.
3. Try **🧑‍💻 Office Mode** for a ready-made work-day routine.
4. In **Settings** configure Quiet Hours, meeting awareness, custom sounds and the voice-line browser.
5. Tap **🔕 Im 1 tiếng** to silence reminders for an hour.

## Requirements

- iOS 16.0 or later (iPhone; iPad runs it too).
- To build locally: macOS with Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

## Privacy

- No network code, no account, no analytics, no third-party SDKs. Everything is stored on the device.
- Permissions, each requested only when needed:
  - **Notifications** — during onboarding.
  - **Microphone** — the first time you tap Record.
  - **Calendar** — only when you switch on "Tự im khi đang họp" (read-only, never leaves the device).

## How scheduling works

iOS keeps at most 64 pending local notifications per app, and a repeating trigger always plays the same sound. To get a different random voice line each time and to apply Quiet Hours / meetings per occurrence, the app schedules **individual one-shot notifications** in a rolling window:

1. Every enabled reminder is expanded into occurrences in the next 14 days.
2. Occurrences are sorted, overrides are applied (silence → meetings → quiet hours), a random voice line is picked per occurrence, and the first **60** are kept (4 slots spare for snoozes/tests).
3. The app-managed pending requests are replaced with this plan.

The window is refilled on every app foreground, every reminder/settings change, every notification action, and opportunistically by a background app refresh task. With many frequent reminders the window may cover only a few days; if the app is never opened and iOS never grants background refresh, reminders stop after the last planned one.

## iOS limitations

| Constraint | Consequence / fallback |
|---|---|
| Notification sounds must be `.wav`/`.caf`/`.aiff` (Linear PCM / IMA4 / µLaw / aLaw), ≤ 30 s | Bundled lines are PCM wav ≤ 8 s; user audio is converted to PCM `.caf` and trimmed to 10 s. |
| 64 pending notifications | Rolling 60-item window, refilled at the points above. |
| The app cannot run code when a notification fires | Voice lines are picked at scheduling time; "recent history" updates when you see or tap a notification. |
| Focus / Do Not Disturb / silent switch | Respected, never bypassed (no Critical Alerts). The silent switch mutes the voice; the banner still shows. |
| Quiet mode | Uses the passive interruption level: delivered silently to Notification Center. |
| Background execution | Only an opportunistic `BGAppRefreshTask`; no audio background mode or keep-alive hacks. |
| Calendar | Busy intervals are read at scheduling time; meetings created later are picked up at the next refill. |
| Custom reminder titles | They use the generic voice-line pool; on-device TTS of arbitrary titles is a phase-2 idea. |

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) §5 for details.

## Voice content

Voice lines are generated offline with VieNeu-TTS and shipped as 16-bit PCM `.wav` files. To add lines, edit `tools/voicegen/lines_friend.json` and run `tools/voicegen/generate.py` — see its README for setup and options.

## Project structure

```
TingTon/
├── project.yml                  XcodeGen spec (the .xcodeproj is generated)
├── TingTon/
│   ├── Info.plist
│   ├── Sources/
│   │   ├── App/                 app entry, AppModel, delegates
│   │   ├── Models/              Reminder, Recurrence, settings, voice pack…
│   │   ├── Core/                pure logic: recurrence, planner, picker, Office routine
│   │   ├── Services/            scheduler, audio, calendar, background refresh, intents
│   │   └── Views/
│   │       ├── Components/
│   │       ├── Onboarding/
│   │       ├── Home/
│   │       ├── Editor/
│   │       ├── Office/
│   │       ├── Settings/
│   │       └── Sound/
│   └── Resources/
│       ├── Assets.xcassets
│       └── Voice/
│           ├── VoicePack_friend.json
│           └── Audio/*.wav
├── TingTonTests/
│   ├── CoreTests/
│   └── ServiceTests/
├── TingTonUITests/
├── tools/voicegen/              voice-line generation (not part of the app target)
├── docs/ARCHITECTURE.md         design document
└── .github/workflows/build-ipa.yml
```

## Tests

```bash
xcodegen generate
xcodebuild test -project TingTon.xcodeproj -scheme TingTon \
  -destination 'platform=iOS Simulator,name=iPhone 16' CODE_SIGNING_ALLOWED=NO
```

In CI the independent `test` job runs the same scheme on the newest available iPhone simulator and uploads `TestResults.xcresult` as the `TingTon-test-results` artifact (7 days).

## CI

GitHub Actions (`.github/workflows/build-ipa.yml`) on macOS runners:

- **`build`** — builds an **unsigned IPA** and uploads it as the `TingTon-ipa` artifact (kept 30 days). Pushing a tag `v*` also publishes a **GitHub Release** with the IPA attached.
- **`test`** — runs unit and UI tests; it does not block the IPA/release job.

## Download

Grab `TingTon-unsigned.ipa` from the latest [GitHub Release](../../releases), or from the `TingTon-ipa` artifact of a workflow run.

## Install

The IPA is unsigned, so it must be signed before it runs on a device:

- **AltStore / Sideloadly** — sign with your Apple ID. A free Apple ID's signature expires after 7 days and must be refreshed.
- **TrollStore** — installs the IPA permanently on supported iOS versions.
- **Re-sign yourself** — with `zsign` or Xcode and your own certificate/profile.

## Build locally

```bash
brew install xcodegen
xcodegen generate
open TingTon.xcodeproj
```

## Design document

[`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)

## Credits

Voice lines generated with [VieNeu-TTS](https://github.com/pnnbao97/VieNeu-TTS) (Apache-2.0).
