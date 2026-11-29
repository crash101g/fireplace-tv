#!/usr/bin/env bash
# Plays the Fireplace loop full screen on Linux (Pop!_OS, Ubuntu, ...) or macOS, forever.
# (Windows: use play-windows.ps1.)
# Usage: ./play-local.sh             # play (Esc or q to quit)
#        ./play-local.sh --mute      # no crackle
#        ./play-local.sh --install   # add "Fireplace" to the app launcher / ~/Applications
#        ./play-local.sh --uninstall # remove it again
# Works with the bash 3.2 that ships with macOS, so empty arrays use ${A[@]+"${A[@]}"}.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
VIDEO="$DIR/Fireplace.mp4"
ICON="$DIR/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"
OS="$(uname -s)"
# Apps started from the Dock/Finder get a bare PATH without Homebrew.
[ "$OS" = Darwin ] && PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"

notify() {
  echo "$1" >&2
  [ -t 2 ] && return 0
  if [ "$OS" = Darwin ]; then osascript -e "display notification \"$1\" with title \"Fireplace\"" 2>/dev/null || true
  elif command -v notify-send >/dev/null; then notify-send "Fireplace" "$1" || true; fi
}

install_linux() {
  local desktop="$HOME/.local/share/applications/fireplace.desktop"
  mkdir -p "$(dirname "$desktop")"
  cat > "$desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Fireplace
Comment=Full-screen looping fireplace
Exec="$DIR/play-local.sh"
Icon=$( [ -f "$ICON" ] && echo "$ICON" || echo video-x-generic )
Terminal=false
SingleMainWindow=true
Categories=AudioVideo;Video;
EOF
  chmod +x "$desktop"
  update-desktop-database "$(dirname "$desktop")" 2>/dev/null || true
  echo "Added 'Fireplace' to your app launcher."
}

install_mac() {
  local app="$HOME/Applications/Fireplace.app"
  rm -rf "$app"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
  cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Fireplace</string>
  <key>CFBundleIdentifier</key><string>com.crash101g.fireplace</string>
  <key>CFBundleExecutable</key><string>Fireplace</string>
  <key>CFBundleIconFile</key><string>Fireplace</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
  printf '#!/bin/bash\nexec "%s/play-local.sh"\n' "$DIR" > "$app/Contents/MacOS/Fireplace"
  chmod +x "$app/Contents/MacOS/Fireplace"
  [ -f "$ICON" ] && sips -s format icns "$ICON" --out "$app/Contents/Resources/Fireplace.icns" >/dev/null 2>&1 || true
  echo "Added Fireplace.app to $HOME/Applications (find it in Launchpad / Spotlight)."
}

case "${1:-}" in
  --install) if [ "$OS" = Darwin ]; then install_mac; else install_linux; fi; exit 0 ;;
  --uninstall)
    rm -rf "$HOME/.local/share/applications/fireplace.desktop" "$HOME/Applications/Fireplace.app"
    echo "Removed launcher."; exit 0 ;;
esac

[ -f "$VIDEO" ] || { echo "No $VIDEO yet. Run: NO_APK=1 ./build.sh"; exit 1; }
MUTE=0; [ "${1:-}" = --mute ] && MUTE=1

# Only one fire at a time.
LOCKDIR="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}"
LOCK="${LOCKDIR%/}/fireplace-$(id -u).lock"
if command -v flock >/dev/null; then
  # Linux: the lock is on fd 9, which the player inherits through exec, so it is held until
  # the player quits (and released automatically if it crashes).
  exec 9>"$LOCK"
  flock -n 9 || { notify "Fireplace is already running."; exit 0; }
else
  # macOS has no flock: keep a PID file. exec keeps our PID, and the player's command line
  # contains the video path, so a stale or reused PID is not mistaken for a running fire.
  PIDFILE="$LOCK.pid"
  OLD="$(cat "$PIDFILE" 2>/dev/null || true)"
  if [ -n "$OLD" ] && kill -0 "$OLD" 2>/dev/null && ps -p "$OLD" -o command= 2>/dev/null | grep -qF "$VIDEO"; then
    notify "Fireplace is already running."; exit 0
  fi
  echo $$ > "$PIDFILE"
fi

# Keep the screen from blanking while the fire is on.
INHIBIT=()
if [ "$OS" = Darwin ]; then INHIBIT=(caffeinate -di)
elif command -v systemd-inhibit >/dev/null; then   # GNOME/COSMIC honour this inhibit
  INHIBIT=(systemd-inhibit --what=idle:sleep --who="Fireplace" --why="Fireplace playing")
fi

VLC=""
if command -v vlc >/dev/null; then VLC=vlc
elif [ -x /Applications/VLC.app/Contents/MacOS/VLC ]; then VLC=/Applications/VLC.app/Contents/MacOS/VLC; fi

A=()
if command -v mpv >/dev/null; then
  # The clip ends on the frame it starts with; mpv's file loop replays it seamlessly.
  [ $MUTE = 1 ] && A=(--mute=yes)
  exec ${INHIBIT[@]+"${INHIBIT[@]}"} mpv --fs --loop-file=inf --no-osc --osd-level=0 --cursor-autohide=always \
       --stop-screensaver=yes --title="Fireplace" ${A[@]+"${A[@]}"} "$VIDEO"
elif [ -n "$VLC" ]; then
  [ $MUTE = 1 ] && A=(--no-audio)
  exec ${INHIBIT[@]+"${INHIBIT[@]}"} "$VLC" --fullscreen --loop --no-video-title-show --qt-minimal-view ${A[@]+"${A[@]}"} "$VIDEO"
elif command -v ffplay >/dev/null; then
  [ $MUTE = 1 ] && A=(-an)
  exec ${INHIBIT[@]+"${INHIBIT[@]}"} ffplay -fs -loop 0 -autoexit -loglevel error -window_title "Fireplace" ${A[@]+"${A[@]}"} "$VIDEO"
else
  if [ "$OS" = Darwin ]; then notify "Install a player first: brew install mpv"
  else notify "Install a player first: sudo apt install mpv"; fi
  exit 1
fi
