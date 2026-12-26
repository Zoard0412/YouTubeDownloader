#!/usr/bin/python3
"""A fordítási tábla és a forráskód összevetése: tests/strings-test.py
Hiba, ha egy felületi szöveg nincs lefordítva, vagy a táblában már nem használt szöveg maradt."""
import pathlib, re, sys
sys.dont_write_bytecode = True
root = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(root / "tests"))
import swiftstrings as ss

src = root / "Sources/YouTubeDownloader"
table, twice = ss.table(src / "Support/Translations.swift")
# Diagnosztika és nyelvnevek: ezek szándékosan nem fordíthatók.
skip = {"SelfTest.swift", "CLI.swift", "Main.swift", "Bench.swift", "Translations.swift", "Localization.swift", "LineProcess.swift"}
used, bad = set(), [f"kétszer szerepel: {k}" for k in twice]
for p in sorted(src.rglob("*.swift")):
    if p.name in skip: continue
    s = p.read_text(encoding="utf-8")
    for a, b, key in ss.literals(s):
        where = f"{p.name}:{s.count(chr(10), 0, a) + 1}"
        if key in table:
            used.add(key)
            if p.parent.name == "UI" and not s[:a].endswith("tr("): bad.append(f"{where} nincs tr()-ben: {key}")
        elif s[:a].endswith("tr(") or re.search("[áéíóöőúüűÁÉÍÓÖŐÚÜŰ]", key):
            bad.append(f"{where} nincs lefordítva: {key}")
bad += [f"nem használt: {k}" for k in table if k not in used]
print("\n".join("✗ " + b for b in bad) or f"✓ mind a {len(table)} szöveg le van fordítva, és használatban van")
sys.exit(bool(bad))
