# ffmpeg-for-creators

**Spend less time processing media. Spend more time creating.**

[FFmpeg](https://ffmpeg.org/) recipes and small scripts for artists, streamers and content creators.

I'm Hakim (Doc Surreal), an artist and developer learning FFmpeg in public. This repo collects the commands I actually use, explained in plain English, so you can understand what each one does instead of just pasting it.

**The idea:** let the tools handle the tedious parts of video (converting, resizing, compressing, captions) so you get more time for the creative parts. The art stays human.

[Installation](#install-ffmpeg) · [Scripts](#scripts) · [Recipes](#recipes) · [Cheat Sheet](CHEATSHEET.md) · [Roadmap](#roadmap) · [Changelog](CHANGELOG.md) · [Contributing](#contributing)

---

## Install FFmpeg

**macOS** (with [Homebrew](https://brew.sh/)):

```bash
brew install ffmpeg
```

**Windows:** `winget install ffmpeg`

**Linux (Debian/Ubuntu):** `sudo apt install ffmpeg`

Check it worked:

```bash
ffmpeg -version
```

> Keep FFmpeg updated (`brew upgrade ffmpeg`). New releases include security fixes, and FFmpeg reads untrusted files all day.

---

## Scripts

### `fit-to-size.sh`: shrink a video under a size limit

Messenger, Discord and email all cap upload sizes. This script works out the best quality that still fits and encodes at that rate. Length, resolution and frame rate stay the same.

```bash
./scripts/fit-to-size.sh "my video.mp4" 99
```

That makes `my video-fit.mp4` under 99 MB. Give a third argument to choose the output name. Your original file is never touched.

**How it works:** file size = bitrate × duration. The script reads the duration with `ffprobe`, subtracts the audio, keeps a 5% safety margin, and gives the rest to the video.

Real result: a 103 MB, 86-second video came out at 63 MB with no visible quality loss, in 33 seconds on an M-series MacBook Air.

---

## Recipes

For the organized quick reference, see the [living FFmpeg cheat sheet](CHEATSHEET.md). It grows as recipes and scripts are added.

Replace `input.mp4` and `output.mp4` with your own file names. Put quotes around names with spaces.

### Inspect a video

```bash
ffprobe -v error -show_entries format=duration,size -of default=nw=1 input.mp4
```

Prints the length in seconds and the size in bytes. Start here before any size or timing math.

### Convert to MP4 that plays everywhere

```bash
ffmpeg -i input.mov -c:v libx264 -crf 20 -preset slow -c:a aac -b:a 128k -movflags +faststart output.mp4
```

- `-crf 20` sets quality (lower = better and bigger; 18 to 23 is the usual range).
- `-movflags +faststart` lets it start playing before it fully downloads.

### Trim a clip without re-encoding

```bash
ffmpeg -ss 00:01:30 -to 00:02:00 -i input.mp4 -c copy clip.mp4
```

Cuts from 1:30 to 2:00 instantly. With `-c copy` the cut lands on the nearest keyframe, so it can be off by a moment. For a frame-exact cut, drop `-c copy` and let it re-encode.

### Turn a long stream into a timelapse

```bash
ffmpeg -i stream.mp4 -vf "setpts=PTS/120" -an -r 30 -c:v libx264 -crf 20 timelapse.mp4
```

Speeds the video up 120x (2 hours becomes 60 seconds) and drops the audio, which would sound like chipmunks. Change `120` to set the speed.

### Make it vertical for Shorts, TikTok and Reels

Crop the center of a 16:9 video to 9:16:

```bash
ffmpeg -i input.mp4 -vf "crop=ih*9/16:ih,scale=1080:1920" -c:a copy vertical.mp4
```

Or keep the whole frame and add blurred bars instead of cropping:

```bash
ffmpeg -i input.mp4 -filter_complex "[0:v]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg];[0:v]scale=1080:-2[fg];[bg][fg]overlay=(W-w)/2:(H-h)/2" -c:a copy vertical-blur.mp4
```

### Image sequence to video (animation frames)

```bash
ffmpeg -framerate 24 -i frame_%03d.png -c:v libx264 -pix_fmt yuv420p animation.mp4
```

Stitches `frame_001.png`, `frame_002.png` ... into a 24 fps video. `-pix_fmt yuv420p` makes it play in browsers and on phones.

### Video to frames

```bash
ffmpeg -i input.mp4 -vf fps=1 frame_%04d.png
```

Saves one frame per second. Good for thumbnails and reference stills.

### Pull the audio out

```bash
ffmpeg -i input.mp4 -vn -c:a libmp3lame -q:a 2 audio.mp3
```

### Make a GIF

```bash
ffmpeg -i input.mp4 -vf "fps=12,scale=480:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" output.gif
```

Builds a custom color palette first, so the GIF looks much better than the default.

### Add a watermark or logo

```bash
ffmpeg -i input.mp4 -i logo.png -filter_complex "overlay=W-w-40:H-h-40" -c:a copy watermarked.mp4
```

Puts `logo.png` in the bottom-right corner, 40 px from the edges.

---

## Working with AI

I use AI to help write and explain FFmpeg commands. The rule I follow: **never run a command you can't explain.** Ask the AI what each flag does, test on a copy, and check the result yourself.

---

## Roadmap

Explore the [open feature issues](https://github.com/docsurreal/ffmpeg-for-creators/issues) for planned video, audio, image and animation, caption, publishing, automation, and foundation improvements. Planned features are not yet implemented.

## Contributing

Got a recipe that saved you time? Open an issue or a pull request. Plain-English explanations are the whole point, so include one. When adding or changing a recipe, update the [cheat sheet](CHEATSHEET.md#maintenance) and changelog in the same PR as appropriate, and record validation results.

## License

[MIT](LICENSE)
