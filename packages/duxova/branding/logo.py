#!/usr/bin/python3
"""The Duxova logo and the sunny loading shape.

logo.py pack <dir>      write the logo files (branding/logo; needs fontTools and Google Sans Flex)
logo.py spinner <dir>   write the frames of the boot animation as SVG
"""
import math
import sys
from pathlib import Path

ACCENT, ON_TILE, TILE, LIGHT_ACCENT = "#D0BCFF", "#EADDFF", "#4F378B", "#6750A4"
FRAMES, SIZE = 72, 64  # Plymouth shows 30 frames a second


def star(cx, cy, points, outer, inner, tip, dent, turn=0.0):
    """A star with round tips and round inner corners."""
    n = 2 * points
    p = [(cx + (inner if i % 2 else outer) * math.sin(math.pi / points * i + turn),
          cy - (inner if i % 2 else outer) * math.cos(math.pi / points * i + turn)) for i in range(n)]
    path = []
    for i, (x, y) in enumerate(p):
        r = dent if i % 2 else tip
        (ax, ay), (bx, by) = p[i - 1], p[(i + 1) % n]
        ux, uy, vx, vy = ax - x, ay - y, bx - x, by - y
        lu, lv = math.hypot(ux, uy), math.hypot(vx, vy)
        d = r / math.tan(math.acos((ux * vx + uy * vy) / (lu * lv)) / 2)
        path.append(f"{'L' if i else 'M'}{x + ux / lu * d:.2f} {y + uy / lu * d:.2f}"
                    f"A{r} {r} 0 0 {1 - i % 2} {x + vx / lv * d:.2f} {y + vy / lv * d:.2f}")
    return "".join(path) + "Z"


D = "M68 28H126C182 28 228 72 228 128S182 228 126 228H68A40 40 0 0 1 28 188V68A40 40 0 0 1 68 28Z"
MARK = D + star(126, 128, 4, 76, 30, 8, 16)


def svg(view, body, extra=""):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}"{extra}>{body}</svg>\n'


def mark(fill):
    return f'<path fill="{fill}" fill-rule="evenodd" d="{MARK}"/>'


def wordmark():
    """The name in the round Google Sans Flex as outlines: path in font units, width and x-height."""
    import subprocess
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.ttLib import TTFont
    from fontTools.varLib.instancer import instantiateVariableFont
    file = subprocess.check_output(["fc-match", "-f", "%{file}", "Google Sans Flex"], text=True)
    assert "GoogleSansFlex" in file, f"Google Sans Flex is not installed, got {file}"
    font = TTFont(file)
    axes = {a.axisTag: a.defaultValue for a in font["fvar"].axes} | {"wght": 600, "ROND": 100}
    font = instantiateVariableFont(font, axes)
    glyphs, names, x = font.getGlyphSet(), font.getBestCmap(), 0
    pen = SVGPathPen(glyphs, ntos=lambda v: f"{v:.0f}")
    for char in "duxova":
        glyphs[names[ord(char)]].draw(TransformPen(pen, (1, 0, 0, -1, x, 0)))
        x += glyphs[names[ord(char)]].width - font["head"].unitsPerEm * .015
    return pen.getCommands(), x, font["OS/2"].sxHeight


def pack(out):
    path, width, x_height = wordmark()
    scale = 84 / x_height
    view = f"16 16 {252 + width * scale + 12:.0f} 224"
    def name(ink):
        return f'<path fill="{ink}" transform="translate(264 170) scale({scale:.5f})" d="{path}"/>'
    def lockup(accent, ink):
        return svg(view, mark(accent) + name(ink))
    files = {
        "duxova-logo.svg": svg("16 16 224 224", mark(ACCENT)),
        "duxova-logo-light.svg": svg("16 16 224 224", mark(LIGHT_ACCENT)),
        "duxova-logo-mono.svg": svg("16 16 224 224", mark("#000000")),
        "duxova-logo-white.svg": svg("16 16 224 224", mark("#FFFFFF")),  # for places that tint it
        "duxova-name-white.svg": svg(view, name("#FFFFFF")),  # goes over the one above; see shell/plugin/Wordmark.qml
        "duxova-logo-symbolic.svg": svg("16 16 224 224", mark("#bebebe"), ' width="16" height="16"'),
        "duxova-icon.svg": svg("0 0 256 256", f'<rect x="8" y="8" width="240" height="240" rx="64" fill="{TILE}"/>'
                               f'<g transform="translate(35.8 35.8) scale(.72)">{mark(ON_TILE)}</g>'),
        "duxova-wordmark-dark.svg": lockup(ACCENT, "#E6E0E9"),
        "duxova-wordmark-light.svg": lockup(LIGHT_ACCENT, "#1D1B20"),
    }
    for name, text in files.items():
        Path(out, name).write_text(text)


def spinner(out):
    """Turns a quarter in two soft steps while its points grow and shrink; the last frame meets the first."""
    for i in range(FRAMES):
        t = i / FRAMES
        turn = math.pi / 2 * (t - .8 * math.sin(4 * math.pi * t) / (4 * math.pi))
        depth = .5 - .5 * math.cos(4 * math.pi * t)
        shape = star(32, 32, 8, 30, 25.5 - 5 * depth, 3, 3, turn)
        Path(out, f"throbber-{i + 1:04d}.svg").write_text(svg(f"0 0 {SIZE} {SIZE}", f'<path fill="{ACCENT}" d="{shape}"/>', f' width="{SIZE}" height="{SIZE}"'))


if __name__ == "__main__":
    {"pack": pack, "spinner": spinner}[sys.argv[1]](sys.argv[2])
