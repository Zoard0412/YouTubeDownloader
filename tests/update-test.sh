#!/bin/zsh
# A letöltőmotor frissítőjének tesztje helyi mintakiadással, hálózat nélkül.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; BIN="${BIN:-$ROOT/.build/release/YouTubeDownloader}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
FAIL=0
eq() { if [[ "$2" == *"$3"* ]]; then echo "  ✓ $1"; else echo "  ✗ $1: $2"; FAIL=1; fi }
mkdir -p "$TMP/pkg/_internal"; sed 's/2026\.01\.01/2099.01.01/' "$ROOT/tests/fake-yt-dlp" > "$TMP/pkg/yt-dlp_macos"; chmod +x "$TMP/pkg/yt-dlp_macos"; echo x > "$TMP/pkg/_internal/x"
(cd "$TMP/pkg" && zip -qr "$TMP/yt-dlp_macos.zip" .)
(cd "$TMP" && shasum -a 256 yt-dlp_macos.zip > SHA2-256SUMS)
api() { cat > "$TMP/api.json" <<J
{"tag_name": "2099.01.01", "assets": [{"name": "yt-dlp_macos.zip", "size": 1, "browser_download_url": "file://$TMP/yt-dlp_macos.zip"}, {"name": "SHA2-256SUMS", "browser_download_url": "file://$TMP/$1"}]}
J
}
export YTD_RELEASE_API="file://$TMP/api.json"
echo "── motorfrissítés"
echo "0000000000000000000000000000000000000000000000000000000000000000  yt-dlp_macos.zip" > "$TMP/ROSSZ"
api ROSSZ; R="$(YTD_DATA="$TMP/d" "$BIN" --update-engine 2>&1)"
eq "hibás ellenőrzőösszegnél nem telepít" "$R" "ellenőrzőösszege nem egyezik"; eq "marad a régi" "$R" "saját példány: false"
api SHA2-256SUMS; R="$(YTD_DATA="$TMP/d" "$BIN" --update-engine 2>&1)"
eq "jó csomagot telepít és használ" "$R" "utána: 2099.01.01, saját példány: true"
R="$(YTD_DATA="$TMP/d" "$BIN" --update-engine 2>&1)"; eq "másodszor nem tölti le újra" "$R" "előtte: 2099.01.01"
# A korábbi (verzió nélküli mappájú) példányt a következő indítás takarítja el.
mkdir -p "$TMP/d/engine/yt-dlp"; sed 's/2026\.01\.01/2098.01.01/' "$ROOT/tests/fake-yt-dlp" > "$TMP/d/engine/yt-dlp/yt-dlp_macos"; chmod +x "$TMP/d/engine/yt-dlp/yt-dlp_macos"
R="$(YTD_DATA="$TMP/d" "$BIN" --update-engine 2>&1)"; eq "a legfrissebbet választja" "$R" "előtte: 2099.01.01"
eq "a régi példány törlődik" "$(ls "$TMP/d/engine" | tr '\n' '|')|" "yt-dlp-2099.01.01||"
exit $FAIL
