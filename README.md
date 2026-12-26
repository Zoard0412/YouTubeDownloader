# YouTube Letöltő

Natív macOS-app YouTube-videók, lejátszási listák és teljes csatornák letöltésére, a lehető legjobb minőségben.

![Az app ablaka](docs/ablak.png)

## Mit tud

- **Videó, lejátszási lista, csatorna:** elég beilleszteni a linket. A listák és csatornák videói sorban, saját mappába töltődnek; csatornánál a Shorts és az élő adások felvétele is kérhető.
- **Állapot:** méret, sebesség, százalék és hátralévő idő videónként és az egész sorra.
- **Csak hang:** eredeti hang újrakódolás nélkül, M4A vagy MP3.
- **Folytatás:** a sor és a félkész letöltések kilépés után is megmaradnak. Hálózati hiba, a YouTube korlátozása vagy megtelt lemez esetén a sor vár, és nem veszít el semmit.
- **Nem tölti le kétszer**, ami már megvan a mappában.
- **Megjelenés és nyelv:** a rendszer világos vagy sötét módját és nyelvét követi. Választható: magyar, angol, német, spanyol, francia, olasz, lengyel, portugál.

## Telepítés

Kell hozzá: Apple Silicon Mac, macOS 14 vagy újabb, és három segédprogram a [Homebrew](https://brew.sh)-ból:

```bash
brew install yt-dlp ffmpeg deno
```

Ezután töltsd le a legújabb kiadás zip-fájlját a **Releases** oldalról, csomagold ki, és húzd az appot az Alkalmazások mappába.

Az app nincs az Apple által hitelesítve, ezért másik gépen az első megnyitást a macOS letiltja. Ilyenkor: Rendszerbeállítások → Adatvédelem és biztonság → **Megnyitás mindenképp**.

A letöltőmotort (yt-dlp) az app a beállításaiból magától is tudja frissíteni.

## Fordítás forrásból

```bash
./build.sh            # build/YouTubeDownloader.app
./build.sh install    # telepítés az Alkalmazások mappába
```

## Tesztek

```bash
build/YouTubeDownloader.app/Contents/MacOS/YouTubeDownloader --selftest
tests/queue-test.sh        # a letöltési sor, ál-motorral, hálózat nélkül
tests/update-test.sh       # a letöltőmotor frissítése
python3 tests/strings-test.py    # fordítások
```

A `--bench 5000` a teljesítményt méri nagy listával, a `--help` a többi kapcsolót sorolja fel. Az `YTD_DATA` környezeti változó külön adatmappát ad meg, így a próbák nem érnek a saját sorodhoz.

Csak olyan tartalmat tölts le, amelyhez jogod van.
