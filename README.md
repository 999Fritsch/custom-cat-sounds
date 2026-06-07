# custom-cat-sounds

A Minecraft resource pack that replaces **all cat sounds** with your own custom audio.

## Where to put your audio files

Drop your sound files here:

```
assets/minecraft/sounds/custom/cat/
```

You need **9 files**, one per cat sound event. Name them exactly:

| File to add        | Played when…                                  |
| ------------------ | --------------------------------------------- |
| `ambient.ogg`      | A tamed cat idly meows                         |
| `stray_ambient.ogg`| An untamed (stray) cat meows                   |
| `hiss.ogg`         | A cat hisses (e.g. near a creeper / threat)   |
| `purr.ogg`         | A cat purrs                                    |
| `purreow.ogg`      | A cat does the "purreow" while sitting on you  |
| `eat.ogg`          | A cat eats                                     |
| `hurt.ogg`         | A cat takes damage                             |
| `death.ogg`        | A cat dies                                     |
| `beg_for_food.ogg` | A cat begs for food (you hold fish)            |

So a finished file, for example, lives at:
`assets/minecraft/sounds/custom/cat/ambient.ogg`

### Audio format requirements

Minecraft is strict about sound files:

- **Format:** OGG Vorbis (`.ogg`). MP3/WAV will **not** work.
- **Channels:** **Mono.** Stereo sounds ignore distance/direction (they always play at full volume), so mob sounds must be mono to fade with distance.
- **Sample rate:** 44.1 kHz or 48 kHz works well.
- Keep clips short — these are sound effects, not music.

## Converting your audio (batch)

You don't have to convert anything by hand — there's a batch converter that turns
any audio into Minecraft-ready files. It produces **mono, 44.1 kHz, Ogg Vorbis
(`-q:a 4`)** clips that are **loudness-normalized** (two-pass EBU R128,
`I=-16 LUFS, TP=-1.5 dBTP, LRA=11`) so every cat sound plays at the same perceived
volume.

1. Drop your raw files (any name/format) into [`source/`](source/), named after the
   cat event — e.g. `ambient.wav`, `hiss.mp3`, `purr.flac`.
2. Run the converter from the repo root:

   ```powershell
   # Windows / PowerShell
   .\tools\convert.ps1
   ```

   ```sh
   # macOS / Linux / Git Bash
   bash tools/convert.sh
   ```

3. The matching `.ogg` files land in `assets/minecraft/sounds/custom/cat/`
   automatically (the base filename is preserved, so `hiss.mp3` → `hiss.ogg`).

Optionally pass custom paths: `.\tools\convert.ps1 -InputDir D:\raw-meows`, or
`bash tools/convert.sh ./raw ./out`.

> **Why two-pass?** Single-pass loudnorm only estimates the correction. The scripts
> first *measure* each file, then apply loudnorm with those measured values
> (`linear=true`), which lands each clip much closer to the target and keeps volumes
> consistent across all of them.

### One-liner (quick, single-pass)

If you'd rather not use the scripts, this is the single-pass equivalent (slightly less
precise volume matching):

```powershell
# PowerShell
Get-ChildItem .\source\* -Include *.wav,*.mp3,*.ogg,*.flac | ForEach-Object {
  ffmpeg -i $_.FullName -af "loudnorm=I=-16:TP=-1.5:LRA=11" `
    -ar 44100 -ac 1 -c:a libvorbis -q:a 4 `
    ".\assets\minecraft\sounds\custom\cat\$($_.BaseName).ogg"
}
```

```sh
# bash
for f in source/*.{wav,mp3,ogg,flac}; do
  ffmpeg -i "$f" -af "loudnorm=I=-16:TP=-1.5:LRA=11" \
    -ar 44100 -ac 1 -c:a libvorbis -q:a 4 \
    "assets/minecraft/sounds/custom/cat/$(basename "${f%.*}").ogg"
done
```

## How it works

- [`pack.mcmeta`](pack.mcmeta) — pack metadata Minecraft reads to recognize the pack.
- [`assets/minecraft/sounds.json`](assets/minecraft/sounds.json) — remaps each cat
  sound event to your custom files. Each entry uses `"replace": true` so your sound
  **replaces** the vanilla one instead of being randomly mixed in with it.

### Want multiple random variations per sound?

Add numbered files (e.g. `ambient1.ogg`, `ambient2.ogg`, `ambient3.ogg`) and list
them all in `sounds.json`. Minecraft picks one at random each time:

```json
"entity.cat.ambient": {
  "replace": true,
  "subtitle": "subtitles.entity.cat.ambient",
  "sounds": ["custom/cat/ambient1", "custom/cat/ambient2", "custom/cat/ambient3"]
}
```

> Paths in `sounds.json` are relative to `assets/minecraft/sounds/` and **omit** the
> `.ogg` extension. Only reference files that actually exist, or the game logs an error
> and plays silence.

## Installing the pack

1. Add your `.ogg` files as described above.
2. (Optional) Add a 128×128 `pack.png` in the repo root for the pack icon.
3. Zip the **contents** of this folder so that `pack.mcmeta` and `assets/` are at the
   **top level** of the zip (not inside a `custom-cat-sounds/` subfolder).
4. Drop the zip into your Minecraft `resourcepacks` folder:
   - Windows: `%APPDATA%\.minecraft\resourcepacks`
5. In game: **Options → Resource Packs**, move it to the active (right) column, and
   **Done**.

## Pack format / Minecraft version

`pack.mcmeta` declares `pack_format` plus a wide `supported_formats` range, so it loads
on most modern versions. If Minecraft flags the pack as incompatible, set `pack_format`
to match your version:

| Minecraft       | pack_format |
| --------------- | ----------- |
| 1.20.2          | 18          |
| 1.20.3–1.20.4   | 22          |
| 1.20.5–1.20.6   | 32          |
| 1.21–1.21.1     | 34          |
| 1.21.2–1.21.3   | 42          |
| 1.21.4          | 46          |
| 1.21.5          | 55          |

(Resource-pack sounds work the same across all these versions; only the format number
gates the "compatible" label.)
