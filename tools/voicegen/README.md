# voicegen — TingTon default voice pack (offline TTS)

Generates the bundled voice lines with [VieNeu-TTS](file:///home/tobi/development/VieNeu-TTS) (CPU, no network once models are cached).

## Run
```bash
cd tools/voicegen
/home/tobi/development/VieNeu-TTS/.venv/bin/python generate.py \
  --lines lines_friend.json --out ../../TingTon/Resources/Voice   # [--only id1,id2] [--force] [--voice NAME]
```
Existing wavs are skipped unless `--force`. `--list-voices` prints preset voices. ~0.5 RTF on CPU (~10 s per line).

## Output
- `Voice/Audio/<id>.wav` — chime ("tíng" E6 → "ton" C6, ~0.75 s) + 0.12 s gap + speech; 22050 Hz mono 16-bit PCM, peak −1 dBFS, 15 ms fades, ≤ 8 s (warning printed otherwise).
- `Voice/Audio/chime.wav` — chime only (test sound).
- `Voice/VoicePack_<personality>.json` — `{personality, version, lines:{category:[{id,text,audioFile}]}}`.

File names are flattened into the app bundle root, so every `id` must be globally unique.

## Adding / changing lines
1. Edit `lines_friend.json`: add `{"id": "water_11", "text": "...", "speech": null}` under a category (`water, walk, eyes, stretch, breakTime, startWork, lunch, endWork, generic`). `text` is product copy shown in the app; `speech` optionally overrides what the TTS reads (pronunciation fixes).
2. Run the command above (new ids are generated; add `--only id --force` to regenerate one line).
3. Commit the new wav files and the updated pack JSON.

The voice (`voice` in the lines file) is one preset for the whole pack; changing it requires `--force` for all lines.
