#!/usr/bin/env python3
"""The logo as text for fastfetch: two pixels in each character. Usage: rsvg-convert … | magick - gray:- | ascii.py <width> > logo.txt"""
import sys

width = int(sys.argv[1]); data = sys.stdin.buffer.read()
rows = [[v > 127 for v in data[i:i + width]] for i in range(0, len(data), width)]
rows += [[False] * width] * (len(rows) % 2)
for top, bottom in zip(rows[::2], rows[1::2]):
    print(("$1" + "".join(" ▄▀█"[2 * t + b] for t, b in zip(top, bottom))).rstrip())
