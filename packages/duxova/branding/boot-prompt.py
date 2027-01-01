#!/usr/bin/env python3
"""The questions for the passphrase and the PIN code of the disk, per language, and a small font where the one of the boot screen has no letters.

Usage: boot-prompt.py <output dir>
"""
import json, subprocess, sys
from pathlib import Path

here, out = Path(__file__).parent, Path(sys.argv[1])
CJK = {"ja": "Noto Sans CJK JP", "ko": "Noto Sans CJK KR", "zh": "Noto Sans CJK SC"}
out.mkdir(parents=True, exist_ok=True)
for file in sorted((here.parent / "shell/i18n").glob("*.json")):
    words = json.loads(file.read_text())
    lines = [words["boot_passphrase"], words["boot_pin"]]
    text = "".join(lines)
    if set(text) & set("|&\\:\n"): sys.exit(f"{file.stem}: a character in boot_passphrase or boot_pin that sed or systemd reads as more than text")
    (out / file.stem).write_text("\n".join(lines) + "\n")
    if file.stem in CJK:
        from fontTools import subset
        from fontTools.ttLib import TTFont
        from fontTools.varLib import instancer
        path, index = subprocess.run(["fc-match", "-f", "%{file}\n%{index}", CJK[file.stem]], capture_output=True, text=True, check=True).stdout.split("\n")
        font = TTFont(path, fontNumber=int(index) & 0xFFFF)
        options = subset.Options(layout_features=[], notdef_outline=True)
        subsetter = subset.Subsetter(options)
        subsetter.populate(text=text + "".join(map(chr, range(0x20, 0x7F))) + "…")
        subsetter.subset(font)
        missing = set(text) - set(map(chr, font.getBestCmap()))
        if missing: sys.exit(f"{file.stem}: {path} lacks {missing}")
        if "fvar" in font: font = instancer.instantiateVariableFont(font, {"wght": 400})  # the default is the thinnest
        font.save(out / f"{file.stem}.otf")
