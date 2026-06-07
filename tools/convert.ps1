#requires -Version 5.1
<#
.SYNOPSIS
    Batch-convert source audio into Minecraft-ready cat sounds.

.DESCRIPTION
    For every audio file in -InputDir, produces a <name>.ogg in -OutputDir that is:
      * mono, 44.1 kHz
      * Ogg Vorbis (libvorbis -q:a 4)
      * loudness-normalized via TWO-PASS EBU R128 loudnorm
        (target I=-16 LUFS, TP=-1.5 dBTP, LRA=11) so every clip sits at the
        same perceived volume.

    Two-pass = measure each file first, then apply loudnorm with the measured
    values + linear=true. This is far more accurate than a single-pass pass.

.EXAMPLE
    .\tools\convert.ps1
    .\tools\convert.ps1 -InputDir D:\raw-meows
#>
[CmdletBinding()]
param(
    [string]   $InputDir   = (Join-Path $PSScriptRoot '..\source'),
    [string]   $OutputDir  = (Join-Path $PSScriptRoot '..\assets\minecraft\sounds\custom\cat'),
    [string[]] $Extensions = @('*.wav', '*.mp3', '*.ogg', '*.flac', '*.m4a', '*.aiff', '*.aif')
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
    throw 'ffmpeg not found on PATH. Install it (e.g. winget install Gyan.FFmpeg) and retry.'
}

$InputDir = (Resolve-Path $InputDir).Path
if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null }
$OutputDir = (Resolve-Path $OutputDir).Path

$files = Get-ChildItem -Path $InputDir -File -Include $Extensions -Recurse
if (-not $files) { Write-Warning "No audio files found in $InputDir"; return }

$target = 'I=-16:TP=-1.5:LRA=11'

foreach ($f in $files) {
    $out = Join-Path $OutputDir ($f.BaseName + '.ogg')
    Write-Host "==> $($f.Name)" -ForegroundColor Cyan

    # ---- Pass 1: measure loudness on the mono-downmixed signal (JSON -> stderr) ----
    $report = & ffmpeg -hide_banner -nostats -i $f.FullName `
        -af "aformat=channel_layouts=mono,loudnorm=$($target):print_format=json" -f null - 2>&1 | Out-String
    $match = [regex]::Match($report, '(?s)\{.*\}')
    if (-not $match.Success) { Write-Warning '  could not measure loudness; skipping'; continue }
    $m = $match.Value | ConvertFrom-Json

    $filter = "aformat=channel_layouts=mono,loudnorm=$target" +
        ":measured_I=$($m.input_i)" +
        ":measured_TP=$($m.input_tp)" +
        ":measured_LRA=$($m.input_lra)" +
        ":measured_thresh=$($m.input_thresh)" +
        ":offset=$($m.target_offset)" +
        ':linear=true'

    # ---- Pass 2: normalize + downmix + resample + encode ----
    & ffmpeg -hide_banner -y -i $f.FullName `
        -af $filter -ar 44100 -ac 1 -c:a libvorbis -q:a 4 $out
    if ($LASTEXITCODE -ne 0) { Write-Warning "  encode failed for $($f.Name)" }
    else { Write-Host "    -> $out" -ForegroundColor Green }
}

Write-Host 'Done.' -ForegroundColor Green
