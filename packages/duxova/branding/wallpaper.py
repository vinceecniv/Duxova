#!/usr/bin/env python3
"""The default background of Dux Shell ("dank") with the Duxova logo in it, as SVG.

Usage: wallpaper.py > wallpaper.svg
Shapes, places and the contour lines are those of dux-qml-common (MIT, see
LICENSE.dux-shell); the contour lines are "Topography" of Hero Patterns (CC BY 4.0).
"""
import json, re
from pathlib import Path

here = Path(__file__).parent
art = json.loads((here / "wallpaper.json").read_text())
logo = re.search(r' d="([^"]+)"', (here / "logo/duxova-logo.svg").read_text())[1]
SURFACE, PRIMARY = "#141218", "#D0BCFF"
FILL = {"primaryContainer": "#4F378B", "secondaryContainer": "#4A4458", "tertiary": "#EFB8C8"}
x, y, size = 0.842 * 1920, 0.45 * 1080, 0.38 * 1080
shapes = "".join(f'<path fill="{FILL[s["fill"]]}" d="{s["path"]}"/>' for s in art["shapes"])
print(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080">
<defs><pattern id="lines" width="600" height="600" patternUnits="userSpaceOnUse"><path fill="{PRIMARY}" d="{art["pattern"]}"/></pattern></defs>
<rect width="1920" height="1080" fill="{SURFACE}"/><rect width="1920" height="1080" fill="url(#lines)" opacity=".1"/>
{shapes}
<path transform="translate({x - size / 2:.1f} {y - size / 2:.1f}) scale({size / 200:.4f}) translate(-28 -28)" fill="{PRIMARY}" fill-rule="evenodd" d="{logo}"/>
</svg>''')
