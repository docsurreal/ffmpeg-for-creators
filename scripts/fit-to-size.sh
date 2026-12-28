#!/usr/bin/env bash
# fit-to-size.sh: shrink a video so it fits under a file size limit.
#
# Usage:
#   ./scripts/fit-to-size.sh <input> <target-MB> [output]
#
# Example (Facebook Messenger caps uploads at 99.9 MB):
#   ./scripts/fit-to-size.sh "my video.mp4" 99
#
# How it works:
#   file size = bitrate x duration
#   So we read the duration with ffprobe, work out the highest video bitrate
#   that still fits (leaving a 5% safety margin), and encode at that rate.
#   Length, resolution and frame rate stay the same. Only the bitrate changes.

set -euo pipefail

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <input> <target-MB> [output]" >&2
  exit 1
fi

input="$1"
target_mb="$2"
output="${3:-${input%.*}-fit.mp4}"
audio_kbps=128

if [[ ! -f "$input" ]]; then
  echo "Input file not found: $input" >&2
  exit 1
fi

if [[ "$output" == "$input" ]]; then
  echo "Output would overwrite the input. Pick a different output name." >&2
  exit 1
fi

duration=$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$input")

# Total kilobits we can spend, minus 5% headroom, minus the audio track.
video_kbps=$(awk -v mb="$target_mb" -v d="$duration" -v a="$audio_kbps" \
  'BEGIN { k = (mb * 8000 * 0.95) / d - a; printf "%d", k }')

if (( video_kbps < 300 )); then
  echo "Target is too small for this video's length (${video_kbps} kb/s of video)." >&2
  echo "Try a bigger target, or trim or downscale the video first." >&2
  exit 1
fi

echo "Duration: ${duration}s  ->  video ${video_kbps} kb/s + audio ${audio_kbps} kb/s"

ffmpeg -hide_banner -y -i "$input" \
  -c:v libx264 -preset slow \
  -b:v "${video_kbps}k" -maxrate "${video_kbps}k" -bufsize "$((video_kbps * 2))k" \
  -c:a aac -b:a "${audio_kbps}k" \
  -movflags +faststart \
  "$output"

size_bytes=$(wc -c < "$output" | tr -d ' ')
size_mb=$(awk -v b="$size_bytes" 'BEGIN { printf "%.1f", b / 1000000 }')
echo "Done: $output (${size_mb} MB, target ${target_mb} MB)"
