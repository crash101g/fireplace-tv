# 🔥 Fireplace TV

**A crackling, seamlessly looping fireplace for Google TV, Amazon Fire TV, Linux, macOS and Windows.**

Fireplace TV is a tiny, fully offline Android TV / Google TV / Fire TV app that plays a
full-screen fireplace loop forever. It needs no network, no ads and no account, and it keeps the screen
on until you press **Back** or **Home**. The same loop also plays full screen on
Pop!_OS / Linux, macOS and Windows, and on Google TV it can be your screensaver.

> ⚠️ **This repository contains no video, images or APKs.** It contains only original
> source code and a build script. See [Copyright](#%EF%B8%8F-copyright).

---

## ✨ Highlights

| | |
|---|---|
| 📺 **Made for the big screen** | Leanback launcher banner, landscape, immersive full screen, D-pad friendly |
| 🔥 **Fire TV too** | The same APK sideloads onto Fire TV sticks (Fire OS 5 and newer) |
| 💻 **Plays on computers too** | `play-local.sh` (Linux, macOS) and `play-windows.ps1` (Windows) play the same loop full screen with mpv, VLC or ffplay, one instance at a time |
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

## 🐧 Play it on Pop!_OS / Linux / macOS

Needs `ffmpeg` (with `libx265`), `yt-dlp` and a player:

- **Linux:** `sudo apt install ffmpeg mpv` and `pipx install yt-dlp`
- **macOS:** `brew install ffmpeg yt-dlp mpv` (VLC.app in `/Applications` also works)

```bash
NO_APK=1 ./build.sh            # make Fireplace.mp4 only, no Android SDK needed
./play-local.sh                # full screen forever; Esc / q to quit (one instance only)
./play-local.sh --mute         # no crackle
./play-local.sh --install      # Linux: app launcher entry; macOS: ~/Applications/Fireplace.app
./play-local.sh --uninstall    # remove it again
```

The screen won't blank while the fire is playing (`systemd-inhibit` on Linux, `caffeinate`
on macOS). Starting it a second time just says it's already running.

## 🪟 Play it on Windows

Install a player (`winget install VideoLAN.VLC`, or mpv / ffplay on `PATH`). Then make
`Fireplace.mp4`, either by running `NO_APK=1 ./build.sh` in **Git Bash** or WSL (with
`winget install Gyan.FFmpeg yt-dlp.yt-dlp`), or by copying one built on another machine
into this folder. In PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\play-windows.ps1             # full screen forever
powershell -ExecutionPolicy Bypass -File .\play-windows.ps1 -Mute       # no crackle
powershell -ExecutionPolicy Bypass -File .\play-windows.ps1 -Install    # add "Fireplace" to the Start menu
powershell -ExecutionPolicy Bypass -File .\play-windows.ps1 -Uninstall  # remove it again
```

Only one copy runs at a time, and the PC stays awake while the fire plays.

## 📺 Install on Google TV

Also needs JDK 17+ and the Android SDK (`$ANDROID_HOME`, or by default `~/Android/Sdk` on
Linux, `~/Library/Android/sdk` on macOS, `%LOCALAPPDATA%\Android\Sdk` on Windows).

On the TV, turn on **Settings → System → Developer options → Wireless debugging**
(if Developer options is hidden, tap **About → Android TV OS build** 7 times). Use the
IP and port it shows:

```bash
./build.sh                       # build only → Fireplace.apk
./build.sh 192.168.1.50:37123    # build, install and launch
./build.sh 192.168.1.50          # same, on the classic adb port 5555
```

Accept the **Allow debugging** prompt on the TV the first time.

## 🔥 Install on Amazon Fire TV

Fire TV runs Fire OS, which is Android, so the same `Fireplace.apk` works. It shows up
under **Your Apps & Channels** (on newer models, **Apps → See all**).

1. **Settings → My Fire TV → Developer options → ADB debugging: ON.** If Developer options
   is missing, open **Settings → My Fire TV → About** and click your device name 7 times.
2. Find the stick's IP under **Settings → My Fire TV → About → Network**.
3. Build and install (Fire TV uses the classic adb port 5555):

```bash
./build.sh 192.168.1.60
```

Accept the **Allow USB debugging?** prompt on the TV the first time.

The loop is HEVC, which plays on every current Fire TV (Stick Lite, Stick 3rd gen, 4K,
4K Max, Cube). **If an older stick shows a black screen**, rebuild with H.264, which every
Fire TV can play; the APK will be larger:

```bash
CODEC=h264 ./build.sh 192.168.1.60
```

The screensaver below is for Google TV. Fire OS uses Amazon's own screensaver and may
ignore the setting.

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
    C -->|play-local.sh| L[🐧 Linux / 🍎 macOS]
    C -->|play-windows.ps1| W[🪟 Windows]
    B -->|frame grab| D[banner 320×180 + icon]
    C --> E[Gradle assembleRelease]
    D --> E
    E --> F[Fireplace.apk]
    F -->|adb install -r| G[📺 Google TV / 🔥 Fire TV]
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
- Package `com.crash101g.fireplace`, minSdk 22 (Fire OS 5), targetSdk 35, compileSdk 36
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
