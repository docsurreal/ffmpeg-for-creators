# FFmpeg for Creators | Living Cheat Sheet

A quick reference for everyday media work. Start with the command you need, change the filenames and settings, and check the output.

[Essentials](#essentials) · [Inspect](#inspect) · [Video](#video) · [Audio](#audio) · [Images and animation](#images-and-animation) · [Captions and graphics](#captions-and-graphics) · [Publishing](#publishing) · [Scripts](#scripts) · [Maintenance](#maintenance)

## Essentials

- Replace example filenames with your own. Quote paths with spaces.
- Use `-n` to refuse to overwrite existing output files.
- Test on a short disposable clip first. Keep the original.
- See the [installation instructions](README.md#install-ffmpeg).
- Examples use common FFmpeg encoders; availability depends on your installed build.

| Flag | Meaning |
|---|---|
| `-i` | Input file |
| `-n` | Never overwrite an existing output |
| `-ss` | Seek to a start time |
| `-t` | Output duration |
| `-c:v` / `-c:a` | Video / audio codec |
| `-c copy` | Copy streams without re-encoding |
| `-vf` / `-af` | Video / audio filter |
| `-filter_complex` | Multi-stream filter graph |
| `-crf` | Constant quality for encoders such as libx264; lower means higher quality |
| `-preset` | Encoder speed / compression tradeoff |
| `-b:v` / `-b:a` | Target video / audio bitrate |
| `-r` | Output frame rate |
| `-an` / `-vn` | Disable audio / video |
| `-map` | Choose output streams |
| `-pix_fmt yuv420p` | Widely compatible video pixel format |
| `-movflags +faststart` | Move MP4 metadata to the front for progressive playback |

## Inspect

### Duration and size

```bash
ffprobe -v error -show_entries format=duration,size -of default=nw=1 "input.mp4"
```

### Full stream metadata as JSON

```bash
ffprobe -v error -show_format -show_streams -of json "input.mp4"
```

### Check installed encoders

```bash
ffmpeg -hide_banner -encoders
```

## Video

### Convert to a compatible MP4

```bash
ffmpeg -n -i "input.mp4" -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart "converted.mp4"
```

Use with MOV or other supported input containers too.

### Fast trim without re-encoding

```bash
ffmpeg -n -ss 00:00:01 -i "input.mp4" -t 2 -c copy "clip.mp4"
```

Start and end may be affected by keyframes. Use a re-encode for more precise cuts.

### Precise trim with re-encoding

```bash
ffmpeg -n -ss 00:00:01 -i "input.mp4" -t 2 -c:v libx264 -c:a aac "precise.mp4"
```

### Resize to 720p height

```bash
ffmpeg -n -i "input.mp4" -vf "scale=-2:720" -c:v libx264 -c:a aac "resized.mp4"
```

The width is calculated automatically and rounded to an even number.

### Change frame rate

```bash
ffmpeg -n -i "input.mp4" -vf "fps=30" -c:v libx264 -c:a aac "fps30.mp4"
```

### Make a timelapse

```bash
ffmpeg -n -i "input.mp4" -vf "setpts=PTS/4" -an -r 30 -c:v libx264 "timelapse.mp4"
```

Change 4 to the acceleration factor. For instance, 120 is 120x speed.

### Double playback speed with audio

```bash
ffmpeg -n -i "input.mp4" -vf "setpts=PTS/2" -af "atempo=2" -c:v libx264 -c:a aac "speed2x.mp4"
```

Requires an audio stream. For silent video, remove the audio filter and use `-an`.

### Reverse video (silent)

```bash
ffmpeg -n -i "input.mp4" -vf reverse -an -c:v libx264 "reverse.mp4"
```

The reverse filter buffers frames: use short clips.

### Loop a clip three times

```bash
ffmpeg -n -stream_loop 2 -i "input.mp4" -c:v libx264 -c:a aac "loop.mp4"
```

Two additional repeats, three plays total. This does not make the boundary seamless.

## Audio

### Extract audio as MP3

```bash
ffmpeg -n -i "input.mp4" -vn -c:a libmp3lame -q:a 2 "audio.mp3"
```

### Remove audio without re-encoding video

```bash
ffmpeg -n -i "input.mp4" -map 0:v:0 -c:v copy -an "silent.mp4"
```

### Convert MP3 to 48 kHz WAV

```bash
ffmpeg -n -i "audio.mp3" -c:a pcm_s16le -ar 48000 "audio48k-from-mp3.wav"
```

### Normalize perceived loudness

```bash
ffmpeg -n -i "input.wav" -af "loudnorm=I=-16:TP=-1.5:LRA=11" -ar 48000 "normalized.wav"
```

A single-pass example, not a guaranteed delivery-spec result. Measure the output and use two-pass normalization when exact compliance matters.

### Fade audio in and out

```bash
ffmpeg -n -i "input.wav" -af "afade=t=in:st=0:d=1,afade=t=out:st=3:d=1" "fades.wav"
```

This example assumes a four-second input. Adjust the fade-out start for your clip.

### Replace a video's audio

```bash
ffmpeg -n -i "input.mp4" -i "input.wav" -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -shortest "replaced.mp4"
```

Ends when the shorter selected stream ends.

## Images and animation

### Image sequence to MP4

```bash
ffmpeg -n -framerate 24 -start_number 1 -i "frame_%03d.png" -c:v libx264 -pix_fmt yuv420p "animation.mp4"
```

Files should be numbered consecutively starting at `frame_001.png`.

### Extract one image per second

```bash
ffmpeg -n -i "input.mp4" -vf "fps=1" "still_%04d.png"
```

### Extract a thumbnail at one second

```bash
ffmpeg -n -ss 1 -i "input.mp4" -frames:v 1 "thumbnail.png"
```

### Convert a PNG image to JPEG

```bash
ffmpeg -n -i "logo.png" -frames:v 1 -q:v 2 "logo.jpg"
```

JPEG does not preserve transparency.

### Make a contact sheet

```bash
ffmpeg -n -i "input.mp4" -vf "fps=1,scale=160:-2,tile=2x2" -frames:v 1 "contact.png"
```

For this four-frame grid, use a clip at least four seconds long.

### Make a palette-optimized GIF

```bash
ffmpeg -n -i "input.mp4" -vf "fps=12,scale=480:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" "animated.gif"
```

### Make a waveform image

```bash
ffmpeg -n -i "input.wav" -filter_complex "showwavespic=s=960x240:colors=white" -frames:v 1 "waveform.png"
```

## Captions and graphics

### Watermark with a PNG logo

```bash
ffmpeg -n -i "input.mp4" -i "logo.png" -filter_complex "overlay=W-w-20:H-h-20" -c:v libx264 -c:a aac "watermarked.mp4"
```

Placed 20 pixels from the lower-right corner. The logo must fit inside the video.

### Embed selectable subtitles in MP4

```bash
ffmpeg -n -i "input.mp4" -i "captions.srt" -map 0:v:0 -map "0:a?" -map 1:0 -c:v copy -c:a copy -c:s mov_text "subtitled.mp4"
```

Requires compatible source audio and video. SRT timing and basic text are preserved; advanced styling may not be.

### Burn subtitles into video

```bash
ffmpeg -n -i "input.mp4" -vf "subtitles=captions.srt" -c:v libx264 -c:a aac "burned.mp4"
```

Requires FFmpeg with libass. Captions become part of the video image. Use a simple subtitle filename in the working directory to avoid filter-path escaping issues.

## Publishing

### Vertical video, center crop (9:16)

```bash
ffmpeg -n -i "input.mp4" -vf "scale=1080:1920:force_original_aspect_ratio=increase:force_divisible_by=2,crop=1080:1920,setsar=1" -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart "vertical.mp4"
```

Crops content at the edges. Check that the subject stays inside the frame.

### Vertical video, blurred background (9:16)

```bash
ffmpeg -n -i "input.mp4" -filter_complex "[0:v]split=2[b][f];[b]scale=1080:1920:force_original_aspect_ratio=increase:force_divisible_by=2,crop=1080:1920,setsar=1,boxblur=20[bg];[f]scale=1080:1920:force_original_aspect_ratio=decrease:force_divisible_by=2,setsar=1[fg];[bg][fg]overlay=(W-w)/2:(H-h)/2" -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart "vertical-blur.mp4"
```

Retains the foreground composition and fills remaining space with a blurred copy.

### Web-friendly MP4

```bash
ffmpeg -n -i "input.mp4" -c:v libx264 -crf 23 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart "web.mp4"
```

These are generic export examples, not official platform presets or guarantees of upload eligibility.

## Scripts

### Compress toward a target size

```bash
./scripts/fit-to-size.sh "input.mp4" 99 "compressed.mp4"
```

Target is in decimal MB. Choose an unused output path. The existing script can overwrite an existing output and does not yet enforce the final size limit; see [issue #41](https://github.com/docsurreal/ffmpeg-for-creators/issues/41). Inspect the actual result before uploading.

## Maintenance

**Validation (2026-12-28):** All 31 standalone FFmpeg/FFprobe examples completed successfully on Linux with FFmpeg 7.1.6 using generated four-second video, test tones, image fixtures and sample captions. Selected output metadata, dimensions, stream mappings and image formats were inspected. The existing compression script was excluded from this smoke test. Other operating systems and encoder builds have not been verified in this pass.

This is a living reference, not a release manifest. A command here does not imply a production-ready script or a closed feature issue.

When adding or changing a recipe:

1. Keep it in its relevant media category.
2. Include purpose, command, adjustable options, dependencies and known limitations.
3. Validate it on disposable test media; record FFmpeg version, platform and outcome.
4. Update the corresponding [issue](https://github.com/docsurreal/ffmpeg-for-creators/issues), README links and [changelog](CHANGELOG.md) in the same pull request when relevant.
5. Preserve existing examples unless a correction or replacement is documented.

Follow the [feature backlog](https://github.com/docsurreal/ffmpeg-for-creators/issues) for planned scripts, tests and reusable functions.

