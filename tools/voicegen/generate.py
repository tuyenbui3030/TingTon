#!/usr/bin/env python3
"""Generate the TingTon voice pack (offline TTS via VieNeu-TTS).

Run with the VieNeu venv:
  /home/tobi/development/VieNeu-TTS/.venv/bin/python generate.py \
      --lines lines_friend.json --out ../../TingTon/Resources/Voice [--only id1,id2] [--force]

Each clip = two-note doorbell chime ("tíng" E6, "ton" C6) + 0.12 s gap + TTS speech,
22050 Hz mono 16-bit PCM WAV, peak -1 dBFS.
"""
import argparse
import json
import sys
import time
import wave
from pathlib import Path

import numpy as np
import soxr

SR_OUT = 22050
SR_CHIME = 44100
CHIME_LEN = 0.75
GAP = 0.12
FADE = 0.015
PEAK_DB = -1.0
MAX_TOTAL = 8.0
HERE = Path(__file__).resolve().parent


def make_chime(sr=SR_CHIME):
    """Bright bell E6 then C6, slightly overlapping, ~0.75 s total."""
    n = int(CHIME_LEN * sr)
    out = np.zeros(n)
    # inharmonic bell partials: (ratio, amplitude, decay-rate multiplier)
    partials = [(1.0, 1.0, 1.0), (2.76, 0.45, 1.6), (5.40, 0.22, 2.4), (8.93, 0.10, 3.5)]

    def note(freq, dur, tau):
        m = int(dur * sr)
        t = np.arange(m) / sr
        sig = np.zeros(m)
        for r, a, d in partials:
            sig += a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * d / tau)
        attack = np.minimum(t / 0.004, 1.0)  # fast attack
        return sig * attack

    n1 = note(1318.51, CHIME_LEN, 0.16)            # E6 "tíng"
    start2 = int(0.27 * sr)                        # overlaps tail of first note
    n2 = note(1046.50, CHIME_LEN - 0.27, 0.20)     # C6 "ton"
    out += n1
    out[start2:start2 + len(n2)] += 0.95 * n2
    # short release so it ends at exact zero
    rel = int(0.02 * sr)
    out[-rel:] *= np.linspace(1, 0, rel)
    return out / np.max(np.abs(out)), sr


def peak_norm(x, db=PEAK_DB):
    p = np.max(np.abs(x))
    return x if p == 0 else x * (10 ** (db / 20) / p)


def trim_silence(x, sr, thresh_db=-42.0, pad=0.03):
    frame = int(0.01 * sr)
    nf = len(x) // frame
    if nf == 0:
        return x
    rms = np.sqrt(np.mean(x[:nf * frame].reshape(nf, frame) ** 2, axis=1))
    ref = np.max(rms) or 1.0
    idx = np.where(20 * np.log10(rms / ref + 1e-12) > thresh_db)[0]
    if len(idx) == 0:
        return x
    a = max(idx[0] * frame - int(pad * sr), 0)
    b = min((idx[-1] + 1) * frame + int(pad * sr), len(x))
    return x[a:b]


def longest_silence(x, sr, thresh_db=-45.0):
    """Longest internal run (s) of frames below thresh relative to peak."""
    frame = int(0.01 * sr)
    nf = len(x) // frame
    if nf == 0:
        return 0.0
    rms = np.sqrt(np.mean(x[:nf * frame].reshape(nf, frame) ** 2, axis=1))
    quiet = 20 * np.log10(rms / (np.max(rms) or 1) + 1e-12) < thresh_db
    best = cur = 0
    for q in quiet:
        cur = cur + 1 if q else 0
        best = max(best, cur)
    return best * 0.01


def fade(x, sr, sec=FADE):
    n = int(sec * sr)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def write_wav(path, x):
    pcm = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR_OUT)
        w.writeframes(pcm.tobytes())


def synth_speech(tts, text, voice, sr_tts):
    audio = np.asarray(tts.infer(text, voice=voice), dtype=np.float64).squeeze()
    audio = trim_silence(audio, sr_tts)
    audio = peak_norm(audio, -3.0)
    audio = soxr.resample(audio, sr_tts, SR_OUT, quality="VHQ")
    return fade(audio, SR_OUT)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--lines", default=str(HERE / "lines_friend.json"))
    ap.add_argument("--out", default=str(HERE / "../../TingTon/Resources/Voice"))
    ap.add_argument("--only", default="", help="comma-separated line ids")
    ap.add_argument("--force", action="store_true", help="overwrite existing wav files")
    ap.add_argument("--voice", default=None, help="override preset voice (default: 'voice' in lines file)")
    ap.add_argument("--sr-tts", type=int, default=48000, help="sample rate returned by the TTS")
    ap.add_argument("--no-pack", action="store_true", help="do not write VoicePack json")
    ap.add_argument("--list-voices", action="store_true")
    args = ap.parse_args()

    from vieneu import Vieneu
    tts = Vieneu()
    if args.list_voices:
        for label, vid in tts.list_preset_voices():
            print(f"{vid}\t{label}")
        return 0

    src = json.loads(Path(args.lines).read_text(encoding="utf-8"))
    voice = args.voice or src.get("voice")
    if not voice:
        sys.exit("no voice: set 'voice' in the lines file or pass --voice")
    out = Path(args.out)
    audio_dir = out / "Audio"
    audio_dir.mkdir(parents=True, exist_ok=True)
    only = {s for s in args.only.split(",") if s}

    chime, csr = make_chime()
    chime = soxr.resample(chime, csr, SR_OUT, quality="VHQ")
    chime_path = audio_dir / "chime.wav"
    if args.force or not chime_path.exists():
        write_wav(chime_path, peak_norm(chime))
    gap = np.zeros(int(GAP * SR_OUT))
    chime_part = chime * 0.7  # keep the chime a bit under the voice

    long_lines, stats = [], []
    t0 = time.time()
    for cat, items in src["lines"].items():
        for it in items:
            lid = it["id"]
            if only and lid not in only:
                continue
            path = audio_dir / f"{lid}.wav"
            if path.exists() and not args.force:
                print(f"skip {lid} (exists)", flush=True)
                continue
            text = it.get("speech") or it["text"]
            sp = synth_speech(tts, text, voice, args.sr_tts)
            full = fade(peak_norm(np.concatenate([chime_part, gap, sp])), SR_OUT)
            write_wav(path, full)
            dur = len(full) / SR_OUT
            sil = longest_silence(sp, SR_OUT)
            stats.append((lid, dur, sil))
            flag = ""
            if dur > MAX_TOTAL:
                long_lines.append((lid, dur))
                flag = "  !! >8s"
            print(f"{lid}: {dur:.2f}s speech={len(sp)/SR_OUT:.2f}s maxgap={sil:.2f}s{flag}", flush=True)
    print(f"done {len(stats)} clips in {time.time()-t0:.0f}s voice={voice}")
    for lid, d in long_lines:
        print(f"WARNING: {lid} is {d:.2f}s (> {MAX_TOTAL}s)")

    if not args.no_pack:
        pack = {"personality": src["personality"], "version": 1, "lines": {}}
        for cat, items in src["lines"].items():
            pack["lines"][cat] = [
                {"id": it["id"], "text": it["text"], "audioFile": f"{it['id']}.wav"}
                for it in items if (audio_dir / f"{it['id']}.wav").exists()
            ]
        pack_path = out / f"VoicePack_{src['personality']}.json"
        pack_path.write_text(json.dumps(pack, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"wrote {pack_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
