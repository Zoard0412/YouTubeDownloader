#!/bin/zsh
# A sorkezelő tesztje ál-motorral, hálózat nélkül: tests/queue-test.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="${BIN:-$ROOT/.build/release/YouTubeDownloader}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export YTD_ENGINE="$ROOT/tests/fake-yt-dlp"
t() { export YTD_DATA="$TMP/$1-data" OUT="$TMP/$1" FAKE_LOG="$TMP/$1.log"; mkdir -p "$OUT"; mkdir -p "$TMP/$1-tmp"; O="$TMP/$1-tmp/o"; echo "── $1"; }
has() { if [[ -e "$OUT/$1" ]]; then echo "  ✓ $1"; else echo "  ✗ hiányzik: $1"; find "$OUT"; touch "$TMP/FAIL"; fi }
eq() { if [[ "$2" == "$3" ]]; then echo "  ✓ $1"; else echo "  ✗ $1: »$2« ≠ »$3«"; touch "$TMP/FAIL"; fi }
P="https://www.youtube.com/playlist?list=PLteszt"

test_lista() {
t lista; FAKE_IDS=okay0000001,priv0000001,flak0000001,live0000001,same0000001,same0000002 "$BIN" --run "$P" --out "$OUT" --fast >"$O" 2>&1
has "Teszt： lista？/01 - Videó okay0000001.mkv"; has "Teszt： lista？/03 - Videó flak0000001.mkv"; has "Teszt： lista？/06 - Azonos cím.mkv"
eq "összesítés" "$(grep ÖSSZESEN "$O")" "ÖSSZESEN 6 / 6, hibás 1, 4,0 MB"
eq "nem marad munkamappa a kész videókhoz" "$(find "$OUT" -path '*.letoltes/*' -maxdepth 3 -type d | sed 's|.*/||' | tr '\n' ' ')" "priv0000001 "

: > "$FAKE_LOG"; FAKE_IDS=okay0000001,same0000001,okay0000009 "$BIN" --run "$P" --out "$OUT" --fast >"$O" 2>&1
eq "újra hozzáadva csak az új videó jön le" "$(cat "$FAKE_LOG")" "okay0000009"
}

test_csatorna() {
t csatorna; FAKE_IDS=same0000001,same0000002 "$BIN" --run "https://www.youtube.com/@x" --out "$OUT" --fast >"$O" 2>&1
has "Teszt⧸Csatorna/Azonos cím.mkv"; has "Teszt⧸Csatorna/Azonos cím [same0000002].mkv"; has "Teszt⧸Csatorna/Shorts/Videó shrt0000001.mkv"
}

test_korlatozas() {
t korlatozas; FAKE_IDS=okay0000001,botx0000001,okay0000002 "$BIN" --run "$P" --out "$OUT" --fast --blocked-delay 1 >"$O" 2>&1
eq "korlátozáskor vár, majd folytatja" "$(tr '\n' ' ' < "$FAKE_LOG")" "okay0000001 botx0000001 botx0000001 okay0000002 "
eq "a korlátozás nem hiba" "$(grep ÖSSZESEN "$O")" "ÖSSZESEN 3 / 3, hibás 0, 3,0 MB"
}

test_listakorlat() {
t listakorlat; FAKE_LIST_BLOCKED="$TMP/listakorlat-tmp/volt" FAKE_IDS=okay0000001 "$BIN" --run "$P" --out "$OUT" --fast --blocked-delay 1 >"$O" 2>&1
eq "korlátozott listázás is magától folytatódik" "$(grep ÖSSZESEN "$O")" "ÖSSZESEN 1 / 1, hibás 0, 1,0 MB"
}

# Újraindítás utáni levételkor a rejtett, félkész adat is eltűnik, a kész videó marad.
test_maradek() {
t maradek; FAKE_IDS=okay0000001,slow0000001 "$BIN" --run "$P" --out "$OUT" --fast --stop-at 0.3 --stop-id slow0000001 >"$O" 2>&1
eq "van félkész adat" "$(find "$OUT" -path '*.letoltes/*' -type d | sed 's|.*/||')" "slow0000001"
"$BIN" --run --restore-remove --out "$OUT" --fast >"$O" 2>&1
eq "levételkor a félkész adat törlődik" "$(find "$OUT" -name .letoltes | wc -l | tr -d ' ')" "0"
has "Teszt： lista？/01 - Videó okay0000001.mkv"
}

# Két azonos című lista ugyanabba a mappába tölt: a közös videó csak egyszer jöhet le.
test_kozos() {
t kozos; FAKE_IDS=okay0000001,okay0000002 "$BIN" --run "$P" "${P}2" --out "$OUT" --fast >"$O" 2>&1
eq "a közös videók egyszer jönnek le" "$(sort "$FAKE_LOG" | tr '\n' ' ')" "okay0000001 okay0000002 "
}

test_serult() {
t serult; mkdir -p "$YTD_DATA"; echo '{"jobs": [{"hibás' > "$YTD_DATA/queue.json"
FAKE_IDS=okay0000001 "$BIN" --run "$P" --restore --out "$OUT" --fast >"$O" 2>&1
eq "a sérült sor félre van téve" "$(cat "$YTD_DATA/queue.serult.json")" '{"jobs": [{"hibás'
has "Teszt： lista？/01 - Videó okay0000001.mkv"
}

test_lemez() {
t lemez; FAKE_IDS=huge0000001,okay0000002 "$BIN" --run "$P" --out "$OUT" --fast >"$O" 2>&1
eq "nem kezd bele, ha nem fér el" "$(grep -c 'Nincs elég hely' "$O")" "1"
eq "a videó a sorban marad" "$(grep ÖSSZESEN "$O")" "ÖSSZESEN 0 / 2, hibás 0, 0 bájt"
}

test_folytatas() {
t folytatas; FAKE_IDS=okay0000001,slow0000001,okay0000002 "$BIN" --run "$P" --out "$OUT" --fast --stop-after 2.5 >"$O" 2>&1
eq "szünetkor félbemarad" "$(grep -c 'ÖSSZESEN 1 / 3' "$O")" "1"
"$BIN" --run --restore --out "$OUT" --fast >"$O" 2>&1
eq "újraindítás után visszatölti" "$(grep -c 'visszatöltve: 1 / 3' "$O")" "1"
eq "onnan folytatja, ahol abbamaradt" "$(grep -c 'resume slow0000001' "$FAKE_LOG")" "1"
has "Teszt： lista？/02 - Videó slow0000001.mkv"; has "Teszt： lista？/03 - Videó okay0000002.mkv"
}

test_sorrend() {
t sorrend; FAKE_IDS=okay0000001,okay0000002,okay0000003 "$BIN" --run "$P" "https://youtu.be/slow0000009" --out "$OUT" --fast >"$O" 2>&1
eq "az önálló videó előrekerül" "$(head -1 "$FAKE_LOG")" "slow0000009"
has "Videó slow0000009.mkv"
}

test_hang() {
t hang; export FAKE_IDS=okay0000001,okay0000002
"$BIN" --run "$P" --out "$OUT" --fast >"$O" 2>&1
: > "$FAKE_LOG"; "$BIN" --run "$P" --out "$OUT" --fast --quality audioM4A >"$O" 2>&1
has "Teszt： lista？/01 - Videó okay0000001.mkv"; has "Teszt： lista？/01 - Videó okay0000001.m4a"; has "Teszt： lista？/02 - Videó okay0000002.m4a"
eq "a kép megléte mellett a hang külön lejön" "$(grep -c '^hang' "$FAKE_LOG")" "2"
: > "$FAKE_LOG"; "$BIN" --run "$P" --out "$OUT" --fast --quality audioM4A >"$O" 2>&1
eq "a meglévő hang nem jön le újra" "$(cat "$FAKE_LOG")" ""
"$BIN" --run "$P" --out "$OUT" --fast --quality audioMP3 >"$O" 2>&1
has "Teszt： lista？/02 - Videó okay0000002.mp3"
eq "nem marad munkamappa" "$(find "$OUT" -name .letoltes | wc -l | tr -d ' ')" "0"
}

test_hangfolytatas() {
t hangfolytatas; FAKE_IDS=slow0000001,okay0000002 "$BIN" --run "$P" --out "$OUT" --fast --quality audioBest --stop-at 0.3 >"$O" 2>&1
eq "a hang munkamappája külön van" "$(find "$OUT" -path '*.letoltes/*' -type d | sed 's|.*/||')" "slow0000001-audioBest"
"$BIN" --run --restore --out "$OUT" --fast >"$O" 2>&1
eq "a hang onnan folytatódik, ahol abbamaradt" "$(grep -c 'resume slow0000001' "$FAKE_LOG")" "1"
has "Teszt： lista？/01 - Videó slow0000001.opus"; has "Teszt： lista？/02 - Videó okay0000002.opus"
}

# Nyelvváltás után nem keletkezhet új almappa, és semmi sem jöhet le újra.
test_nyelvvaltas() {
t nyelvvaltas
FAKE_IDS=okay0000001 "$BIN" --run "https://www.youtube.com/@x" --out "$OUT" --fast --lang hu >"$O" 2>&1
: > "$FAKE_LOG"; FAKE_IDS=okay0000001 "$BIN" --run "https://www.youtube.com/@x" --out "$OUT" --fast --lang de >"$O" 2>&1
eq "másik nyelven sem jön le újra" "$(cat "$FAKE_LOG")" ""
FAKE_IDS=priv0000001 "$BIN" --run "$P" --out "$OUT" --fast --lang hu >"$O" 2>&1
"$BIN" --run --restore --out "$OUT" --fast --lang en >"$O" 2>&1
eq "a mentett hibaüzenet az új nyelven jelenik meg" "$(grep -c 'Private video\.' "$O")" "1"
}

# A forgatókönyvek külön mappában dolgoznak, ezért egyszerre futhatnak.
NAMES=(lista csatorna korlatozas listakorlat maradek kozos serult lemez folytatas sorrend hang hangfolytatas nyelvvaltas)
for n in $NAMES; do ( test_$n ) > "$TMP/$n.out" 2>&1 & done; wait
for n in $NAMES; do cat "$TMP/$n.out"; done

[[ ! -e "$TMP/FAIL" ]] && echo "✓ minden sorkezelő-teszt rendben" || { echo "✗ van hibás teszt"; exit 1; }
