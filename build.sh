#!/bin/zsh
# A YouTubeDownloader.app („YouTube Letöltő”) összeállítása. Használat:
#   ./build.sh            → fordítás a ./build/YouTubeDownloader.app mappába
#   ./build.sh install    → fordítás és másolás az /Applications mappába (futó példányt nem állít le)
# Diagnosztika: build/YouTubeDownloader.app/Contents/MacOS/YouTubeDownloader --help
# Futásidőben a gépre telepített yt-dlp, ffmpeg és deno kell (brew install yt-dlp ffmpeg deno);
# a yt-dlp az appból is frissíthető.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/YouTubeDownloader.app"
echo "▸ Fordítás (release)…"
LOG="$(mktemp)"; trap 'rm -f "$LOG"' EXIT
# Hibánál meg kell állni, különben az előző fordítás kerülne a csomagba.
swift build -c release --arch arm64 > "$LOG" 2>&1 || { grep -E "error" "$LOG" || cat "$LOG"; echo "✗ Fordítási hiba"; exit 1; }
grep "warning:" "$LOG" || true
BIN="$(swift build -c release --arch arm64 --show-bin-path)/YouTubeDownloader"
[[ -x "$BIN" ]] || { echo "Fordítási hiba"; exit 1; }

echo "▸ App csomag összeállítása…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/YouTubeDownloader"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp -R Resources/*.lproj "$APP/Contents/Resources/"

if [[ ! -f build/AppIcon.icns || scripts/make-icon.swift -nt build/AppIcon.icns ]]; then
    swift scripts/make-icon.swift build/AppIcon.iconset >/dev/null
    iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
    rm -rf build/AppIcon.iconset
fi
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

codesign --force --sign - "$APP" 2>&1 | grep -v "replacing existing signature" || true
codesign --verify --deep --strict "$APP" || { echo "Aláírási hiba"; exit 1; }
echo "✓ Kész: $APP ($(du -sh "$APP" | cut -f1 | tr -d ' '))"

if [[ "${1:-}" == "install" ]]; then
    DEST="/Applications/YouTubeDownloader.app"
    rm -rf "$DEST"
    cp -R "$APP" "$DEST"
    echo "✓ Telepítve: $DEST"
fi
