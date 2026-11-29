# 🔥 Fireplace TV

**A crackling, seamlessly looping fireplace for your Google TV and your Linux desktop.**

Fireplace TV is a tiny, fully offline Android TV / Google TV app that plays a full-screen
fireplace loop forever. It needs no network, no ads and no account, and it keeps the screen
on until you press **Back** or **Home**. The same loop also plays full screen on
Pop!_OS / Linux, and on the TV it can be your screensaver.

> ⚠️ **This repository contains no video, images or APKs.** It contains only original
> source code and a build script. See [Copyright](#%EF%B8%8F-copyright).

---

## ✨ Highlights

| | |
|---|---|
| 📺 **Made for the big screen** | Leanback launcher banner, landscape, immersive full screen, D-pad friendly |
| 🐧 **Plays on Linux too** | `play-local.sh` plays the same loop full screen with mpv, VLC or ffplay |
| ✈️ **100 % offline** | The video is bundled in the APK. The app requests **zero permissions**, not even Internet |
| ♾️ **Seamless loop** | One 60-second clip whose last 2 seconds of picture and sound crossfade into its first 2, so there's no visible or audible seam |
| 🖼️ **Edge-to-edge** | Letterbox bars are detected and cropped so the fire fills the whole 16:9 screen |
| 🪶 **Small** | About **31 MB** for the APK (a 60 s HEVC loop instead of hours of video) |
| 🌙 **Screensaver too** | Optional silent screensaver (Android `DreamService`), set over adb |
| 🧰 **No dependencies** | Plain Java, `MediaPlayer` + `SurfaceView`, no third-party libraries |

## 🎬 Video source

The fireplace footage comes from this YouTube video, which `build.sh` downloads
**on your own machine at build time**:

<https://www.youtube.com/watch?v=mSX3OyW9Rao>

Only the first ~2 minutes are fetched (`yt-dlp --download-sections`). One minute, starting
at `LOOP_START` (default 60 s, to skip any intro), becomes the loop. Want a different
minute? `LOOP_START=180 ./build.sh`. Want a different fireplace? Set `URL`.

## 🐧 Play it on Pop!_OS / Linux

Needs `ffmpeg` (with `libx265`), `yt-dlp` and a player (`sudo apt install mpv`).

```bash
NO_APK=1 ./build.sh            # make Fireplace.mp4 only, no Android SDK needed
./play-local.sh                # full screen forever; Esc / q to quit (one instance only)
./play-local.sh --mute         # no crackle
./play-local.sh --install      # add "Fireplace" to the app launcher
./play-local.sh --uninstall    # remove it again
```

The screen won't blank while the fire is playing.

## 📺 Install on Google TV

Also needs JDK 17+ and the Android SDK (`$ANDROID_HOME` or `~/Android/Sdk`).

On the TV, turn on **Settings → System → Developer options → Wireless debugging**
(if Developer options is hidden, tap **About → Android TV OS build** 7 times). Use the
IP and port it shows:

```bash
./build.sh                       # build only → Fireplace.apk
./build.sh 192.168.1.50:37123    # build, install and launch
./build.sh 192.168.1.50          # same, on the classic adb port 5555
```

Accept the **Allow debugging** prompt on the TV the first time.

## 🌙 Use it as your screensaver

The APK also contains a screensaver that plays the same loop **with the sound off**
whenever the TV goes idle. Google TV's Settings only lists Google's Ambient Mode, so you
pick it with `adb`. Nothing is rooted and the app itself never changes any settings.

```bash
adb connect <TV-IP>:<PORT>
adb shell settings get secure screensaver_components   # note this, to go back later
adb shell settings put secure screensaver_enabled 1
adb shell settings put secure screensaver_components com.crash101g.fireplace/.FireplaceDreamService
```

Or in one step: `SCREENSAVER=1 ./build.sh <TV-IP>:<PORT>`.

To go back, put the value you noted back with `settings put`, or if it was `null`:

```bash
adb shell settings delete secure screensaver_components
```

Uninstalling the app (`adb uninstall com.crash101g.fireplace`) also restores the default.
A Google TV system update can reset the setting; if so, run the `put` commands again.
To hear the fire in the screensaver, set `PLAY_AUDIO = true` in
`FireplaceDreamService.java` and rebuild.

## 🛠️ How it works

```mermaid
flowchart LR
    A[YouTube source] -->|yt-dlp, first ~2 min| B[work/source.mp4]
    B -->|ffmpeg: crop letterbox, 60 s loop,<br/>2 s picture + audio crossfade, x265 CRF 30| C[Fireplace.mp4<br/>res/raw/fireplace.mp4]
    C -->|play-local.sh| L[🐧 Linux desktop]
    B -->|frame grab| D[banner 320×180 + icon]
    C --> E[Gradle assembleRelease]
    D --> E
    E --> F[Fireplace.apk]
    F -->|adb install -r| G[📺 Google TV]
```

### Compression

The loop is HEVC (H.265) at CRF 30 with AAC 128k audio. Test encodes of this source,
with SSIM measured against the CRF 26 encode:

| CRF | Loop size | SSIM vs CRF 26 |
|---|---|---|
| 26 | 43 MB | 1.000 |
| 28 | 36 MB | 0.978 |
| **30 (default)** | **30 MB** | 0.973 |
| 32 | 25 MB | 0.967 |

`CRF=28 ./build.sh` gives a sharper, larger build.

### Tech specs

- Shows on the TV as **Fireplace** (app row and screensaver name)
- Package `com.crash101g.fireplace`, minSdk 24, targetSdk 35, compileSdk 36
- Gradle 9.8.2 + Android Gradle Plugin 9.5.0, debug-signed release build
- `androidResources { noCompress 'mp4' }`, so the video plays straight from the APK
- `LEANBACK_LAUNCHER` + `LAUNCHER`; `leanback`, `touchscreen` and `screen.landscape` features all `required=false`
- `FLAG_KEEP_SCREEN_ON`, immersive mode, `MediaPlayer.setLooping(true)` on a `SurfaceView`
- Pauses in `onPause` and resumes where it left off in `onResume`

Built with [Claude Code](https://claude.com/claude-code).

## ⚖️ Copyright

- **No third-party media is in this repository.** No video, audio, frames, banner, icon
  or APK is committed or released; `.gitignore` excludes them. They exist only on the
  machine of whoever runs `build.sh`.
- The footage belongs to its rights holder, who is not affiliated with this project.
  Before running the build, make sure you have the right to download and use it, and
  follow [YouTube's Terms of Service](https://www.youtube.com/t/terms) and your local laws.
  Builds are for **personal, private use only**. Please don't redistribute the resulting
  APK or video.
- You can use **any fireplace video you have rights to** by changing `URL` (and, if
  needed, `LOOP_START` / `LOOP_LEN`) at the top of `build.sh`.
- Rights holders: if you have a concern, please
  [open an issue](https://github.com/crash101g/fireplace-tv/issues) and it will be
  addressed promptly.

## 📄 License

The original source code and build scripts are released under the [MIT License](LICENSE).
The license covers the code only, not any third-party video, audio or imagery.
