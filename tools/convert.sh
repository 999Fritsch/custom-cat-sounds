#!/usr/bin/env bash
# Batch-convert source audio into Minecraft-ready cat sounds.
#   * mono, 44.1 kHz
#   * Ogg Vorbis (libvorbis -q:a 4)
#   * two-pass EBU R128 loudnorm (I=-16 LUFS, TP=-1.5 dBTP, LRA=11)
#
# Usage: tools/convert.sh [INPUT_DIR] [OUTPUT_DIR]
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
in_dir="${1:-$here/../source}"
out_dir="${2:-$here/../assets/minecraft/sounds/custom/cat}"
target="I=-16:TP=-1.5:LRA=11"

command -v ffmpeg >/dev/null 2>&1 || { echo "ffmpeg not found on PATH"; exit 1; }
mkdir -p "$out_dir"

shopt -s nullglob nocaseglob
files=("$in_dir"/*.{wav,mp3,ogg,flac,m4a,aiff,aif})
shopt -u nullglob nocaseglob
[ ${#files[@]} -gt 0 ] || { echo "No audio files in $in_dir"; exit 0; }

for f in "${files[@]}"; do
  name="$(basename "${f%.*}")"
  out="$out_dir/$name.ogg"
  echo "==> $(basename "$f")"

  # Pass 1: measure on the mono-downmixed signal (JSON -> stderr); split on ".
  report="$(ffmpeg -hide_banner -nostats -i "$f" \
      -af "aformat=channel_layouts=mono,loudnorm=$target:print_format=json" -f null - 2>&1 \
      | sed -n '/^{/,/^}/p')"
  I=$(echo "$report"      | awk -F'"' '/input_i/{print $4}')
  TP=$(echo "$report"     | awk -F'"' '/input_tp/{print $4}')
  LRA=$(echo "$report"    | awk -F'"' '/input_lra/{print $4}')
  THRESH=$(echo "$report" | awk -F'"' '/input_thresh/{print $4}')
  OFFSET=$(echo "$report" | awk -F'"' '/target_offset/{print $4}')

  # Pass 2: normalize + downmix + resample + encode.
  ffmpeg -hide_banner -y -i "$f" \
    -af "aformat=channel_layouts=mono,loudnorm=$target:measured_I=$I:measured_TP=$TP:measured_LRA=$LRA:measured_thresh=$THRESH:offset=$OFFSET:linear=true" \
    -ar 44100 -ac 1 -c:a libvorbis -q:a 4 "$out"
  echo "    -> $out"
done
echo "Done."
