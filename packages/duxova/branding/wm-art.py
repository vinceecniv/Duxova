#!/usr/bin/python3
"""Draw how each window manager places windows. Usage: wm-art.py <output directory>"""
import sys
from pathlib import Path

W, H, X, Y, SW, SH = 1200, 420, 270, 30, 660, 360  # picture, then the screen in it
FOCUS, WINDOW, INK = "#4F378B", "#2B2930", "#CAC4D0"


def window(x, y, w, h, focus=False, dim=False):
    """Coordinates are parts of the screen; outside 0..1 is off screen."""
    x, y, w, h = X + 12 + x * (SW - 24), Y + 40 + y * (SH - 52), w * (SW - 24) - 8, h * (SH - 52) - 8
    text = "".join(f'<rect x="{x + 18:.0f}" y="{y + 24 + i * 20:.0f}" width="{(w - 36) * part:.0f}" height="7" rx="3.5" fill="{INK}" opacity=".35"/>'
                   for i, part in enumerate((.55, .8, .4)) if h > 40 + i * 20)
    return (f'<g opacity="{.4 if dim else 1}"><rect x="{x:.0f}" y="{y:.0f}" width="{w:.0f}" height="{h:.0f}" rx="12" fill="{FOCUS if focus else WINDOW}" '
            f'stroke="{"#D0BCFF" if focus else "#49454F"}" stroke-width="{3 if focus else 1.5}"/>{text}</g>')


def arrows():
    return "".join(f'<path d="{d}" fill="none" stroke="#D0BCFF" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>'
                   for d in ("M52 190 32 210 52 230", "M1148 190 1168 210 1148 230"))


STRIP = [((-.37, 0, .35, 1), "dim"), ((1.02, 0, .35, 1), "dim")]
ART = {
    "niri": ([((0, 0, .5, 1), "focus"), ((.5, 0, .5, 1), ""), *STRIP], True),
    "scroll": ([((0, 0, .5, .5), ""), ((0, .5, .5, .5), "focus"), ((.5, 0, .5, 1), ""), *STRIP], True),
    "hyprland": ([((0, 0, .5, 1), "focus"), ((.5, 0, .5, .5), ""), ((.5, .5, .25, .5), ""), ((.75, .5, .25, .5), "")], False),
    "mango": ([((0, 0, .6, 1), "focus"), ((.6, 0, .4, .34), ""), ((.6, .34, .4, .33), ""), ((.6, .67, .4, .33), "")], False),
    "sway": ([((0, 0, .34, 1), ""), ((.34, 0, .33, 1), "focus"), ((.67, 0, .33, 1), "")], False),
    "labwc": ([((.04, .05, .5, .62), ""), ((.46, .12, .48, .55), ""), ((.24, .34, .5, .6), "focus")], False),
    "miracle": ([((0, 0, .5, 1), ""), ((.5, 0, .5, .5), ""), ((.5, .5, .5, .5), ""), ((.28, .25, .44, .5), "focus")], False),
    "umbriel": ([((0, 0, .6, 1), ""), ((.6, 0, .4, 1), ""), *STRIP, ((.34, .24, .44, .54), "focus")], True),
}
for name, (windows, scrolls) in ART.items():
    body = "".join(window(*box, focus=kind == "focus", dim=kind == "dim") for box, kind in windows)
    Path(sys.argv[1], f"wm-{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">'
        f'<rect x="{X}" y="{Y}" width="{SW}" height="{SH}" rx="22" fill="#1D1B20" stroke="#79747E" stroke-width="2"/>'
        f'<rect x="{X + 12}" y="{Y + 11}" width="{SW - 24}" height="20" rx="10" fill="#36343B"/>'
        f'<rect x="{X + 20}" y="{Y + 17}" width="44" height="8" rx="4" fill="#D0BCFF"/>{body}{arrows() if scrolls else ""}</svg>')
