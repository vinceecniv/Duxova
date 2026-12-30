#!/usr/bin/env python3
"""Duxova designs for the Material wallpapers of Dux Shell, as its first session file.

Usage: wallpapers.py > session.json
Dux Shell draws them itself, so they follow the colors and the light or dark theme. A design can hold a
shape of its own when its path has only absolute M, C, L and Z; the logo is converted to that here.
"""
import json, math, re
from pathlib import Path

logo = re.search(r' d="([^"]+)"', (Path(__file__).parent / "logo/duxova-logo.svg").read_text())[1]


def arc(x1, y1, r, large, sweep, x2, y2):  # a circle's arc as cubics
    dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    d = dx * dx + dy * dy
    r = max(r, math.sqrt(d))
    k = math.sqrt(max(0, r * r / d - 1)) * (-1 if large == sweep else 1)
    cx, cy = (x1 + x2) / 2 + k * dy, (y1 + y2) / 2 - k * dx
    a, b = math.atan2(y1 - cy, x1 - cx), math.atan2(y2 - cy, x2 - cx)
    if sweep and b < a: b += 2 * math.pi
    if not sweep and b > a: b -= 2 * math.pi
    n = max(1, math.ceil(abs(b - a) / (math.pi / 2) - 1e-6)); s = (b - a) / n; t = 4 / 3 * math.tan(s / 4)
    for i in range(n):
        p, q = a + i * s, a + (i + 1) * s
        yield (cx + r * (math.cos(p) - t * math.sin(p)), cy + r * (math.sin(p) + t * math.cos(p)),
               cx + r * (math.cos(q) + t * math.sin(q)), cy + r * (math.sin(q) - t * math.cos(q)),
               cx + r * math.cos(q), cy + r * math.sin(q))


def cubics(path):  # each subpath as a list of points: start, then three per cubic
    tokens = re.findall(r"[A-Za-z]|-?[\d.]+", path); subs = []; i = 0; cmd = ""
    def take(n):
        nonlocal i
        i += n
        return [float(v) for v in tokens[i - n:i]]
    while i < len(tokens):
        if tokens[i].isalpha(): cmd = tokens[i]; i += 1
        if cmd == "Z":
            if subs[-1][-1] != subs[-1][0]: line(subs[-1], subs[-1][0])
            continue
        if cmd == "M": subs.append([tuple(take(2))]); cmd = "L"; continue
        p = subs[-1]; x, y = p[-1]
        if cmd == "L": line(p, tuple(take(2)))
        elif cmd == "H": line(p, (take(1)[0], y))
        elif cmd == "V": line(p, (x, take(1)[0]))
        elif cmd == "C" or cmd == "S":
            if cmd == "S": c1 = (2 * x - p[-2][0], 2 * y - p[-2][1]); v = [*c1, *take(4)]
            else: v = take(6)
            p += [(v[0], v[1]), (v[2], v[3]), (v[4], v[5])]
        elif cmd == "A":
            r, _, _, large, sweep, x2, y2 = take(7)
            for v in arc(x, y, r, large, sweep, x2, y2): p += [(v[0], v[1]), (v[2], v[3]), (v[4], v[5])]
        else: raise ValueError(cmd)
    return subs


def line(points, end):
    (x, y), (u, v) = points[-1], end
    points += [(x + (u - x) / 3, y + (v - y) / 3), (x + 2 * (u - x) / 3, y + 2 * (v - y) / 3), end]


body, star = cubics(logo)
star.reverse()  # Dux Shell fills by winding: the other way round makes a hole
unit = lambda v: f"{(v - 28) / 200:.4f}".rstrip("0").rstrip(".")
text = lambda pts: " ".join(f"{unit(x)} {unit(y)}" for x, y in pts)
LOGO = "".join(f"M{text(s[:1])}" + "".join(f"C{text(s[k:k + 3])}" for k in range(1, len(s), 3)) + "Z" for s in (body, star))


def layer(shape, x, y, size, rotation, fill, overlap="none"):
    item = {"shape": shape, "x": x, "y": y, "size": size, "rotation": rotation, "fill": fill, "overlap": overlap}
    if shape == "logo": item |= {"shape": "blob", "path": LOGO}
    return item


DESIGNS = {
    "duxova": ("Duxova", "topography", .1, [
        layer("softBurst", .842, .45, 1.5, 0, "primaryContainer"), layer("logo", .842, .45, .38, 0, "primary"),
        layer("sunny", .133, .21, .26, 10, "tertiary"), layer("pill", .241, .91, .5, -25, "secondaryContainer")]),
    "duxova-dawn": ("Duxova Dawn", "wiggle", .1, [
        layer("sunny", .5, 1.02, 1.5, 0, "primaryContainer"), layer("logo", .5, .74, .3, 0, "primary"),
        layer("circle", .14, .24, .2, 0, "tertiary"), layer("pill", .86, .26, .42, -35, "secondaryContainer")]),
    "duxova-meadow": ("Duxova Meadow", "bubbles", .08, [
        layer("flower", .12, .86, 1.2, 12, "secondaryContainer"), layer("clover4", .9, .16, .8, 15, "primaryContainer"),
        layer("cookie6", .34, .6, .34, 0, "tertiary", "tertiaryContainer"), layer("logo", .9, .16, .26, 0, "primary")]),
    "duxova-calm": ("Duxova Calm", "none", .1, [
        layer("circle", 1.0, 1.0, 1.7, 0, "primaryContainer"), layer("logo", .885, .8, .24, 0, "primary")]),
}
print(json.dumps({
    # Without this Dux Shell pins five tools of its own.
    "dockPins": {"dock": ["dev.duxlabs.files", "org.mozilla.firefox"]},
    # The same designs as pictures (made from this in a VM), for the places in Dux Shell that only show files.
    "wallpaperFolders": [{"path": "/usr/share/backgrounds/duxova/wallpapers", "recursive": False, "hidden": False, "appearance": ""}],
    "wallpaperPath": "", "isLightMode": False,
    "materialWallpapers": {"": {"shared": {"preset": "duxova", "seed": "#d0bcff"}}},
    "materialWallpaperProfiles": {key: {"name": name, "pattern": pattern, "strength": strength, "layers": layers}
                                  for key, (name, pattern, strength, layers) in DESIGNS.items()},
}, indent=1))
