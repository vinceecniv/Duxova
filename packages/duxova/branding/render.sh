#!/usr/bin/env bash
# Render every Duxova image from the logo files. Usage: render.sh <output dir>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=${1:?output dir}
logo=$here/logo/duxova-logo.svg
BG=#141218 ACCENT=#D0BCFF
mkdir -p "$out"/{plymouth,grub/icons,backgrounds,icons,installer}

rsvg-convert -h 512 "$logo" -o "$out/icons/duxova-logo.png"
for s in 48 128 256; do rsvg-convert -w $s -h $s "$logo" -o "$out/icons/duxova-logo-$s.png"; done

# In the terminal, for fastfetch.
sed 's/viewBox="[^"]*"/viewBox="28 28 200 200"/' "$logo" | rsvg-convert -w 26 -h 26 | magick - -alpha extract -depth 8 gray:- | python3 "$here/ascii.py" 26 > "$out/logo.txt"

# Wallpaper: the default background of Dux Shell with our logo.
wallpaper=$(mktemp); python3 "$here/wallpaper.py" > "$wallpaper"
rsvg-convert -w 3840 -h 2160 "$wallpaper" | magick - -sampling-factor 4:4:4 -quality 94 "$out/backgrounds/duxova.jpg"; rm "$wallpaper"

# Plymouth (two-step): logo as watermark, a turning Material 3 sunny shape as throbber.
rsvg-convert -h 170 "$logo" -o "$out/plymouth/watermark.png"
frames=$(mktemp -d); python3 "$here/logo.py" spinner "$frames"
for f in "$frames"/*.svg; do rsvg-convert "$f" -o "$out/plymouth/$(basename "${f%.svg}").png"; done; rm -r "$frames"
cp "$out/plymouth/throbber-0001.png" "$out/plymouth/animation-0001.png"
svg() { rsvg-convert -o "$out/plymouth/$1.png"; }
# The passphrase field is one pill in two images that touch: Plymouth draws the lock left of the entry,
# and the first bullet half a bullet from the entry's edge.
echo '<svg xmlns="http://www.w3.org/2000/svg" width="326" height="48"><rect x="-47" y="1" width="372" height="46" rx="23" fill="#211F26" stroke="#D0BCFF" stroke-width="2"/></svg>' | svg entry
echo '<svg xmlns="http://www.w3.org/2000/svg" width="14" height="10"><circle cx="7" cy="5" r="4.5" fill="#E6E0E9"/></svg>' | svg bullet
echo '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48"><rect x="1" y="1" width="372" height="46" rx="23" fill="#211F26" stroke="#D0BCFF" stroke-width="2"/><g transform="translate(17 11.5) scale(.72)"><path d="M7 15V10a7 7 0 0 1 14 0v5" fill="none" stroke="#D0BCFF" stroke-width="3"/><rect x="3" y="15" width="22" height="17" rx="5" fill="#D0BCFF"/></g></svg>' | svg lock
echo '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28"><path d="M14 3 L25 15 H19 V21 H9 V15 H3Z M9 23h10v3H9z" fill="#F2B8B5"/></svg>' | svg capslock
echo '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="20"><rect x="1" y="1" width="26" height="18" rx="4" fill="none" stroke="#CAC4D0" stroke-width="2"/><path d="M6 7h16M6 12h16" stroke="#CAC4D0" stroke-width="2" stroke-dasharray="3 2"/></svg>' | svg keyboard

# GRUB: flat background with the logo, rounded selection as a 9-slice.
magick -size 1920x1080 xc:"$BG" \( "$out/icons/duxova-logo.png" -resize x170 \) -gravity north -geometry +0+160 -composite -depth 8 "PNG24:$out/grub/background.png"
slice() { # slice <name> <fill>
  magick -size 30x30 xc:none -fill "$2" -draw 'roundrectangle 0,0 29,29 10,10' "$out/grub/$1.png"
  local x y; declare -A X=([w]=0 [c]=10 [e]=20) Y=([n]=0 [c]=10 [s]=20)
  for y in n c s; do for x in w c e; do
    k=$y$x; case $k in cc) k=c;; nc) k=n;; sc) k=s;; cw) k=w;; ce) k=e;; esac
    magick "$out/grub/$1.png" -crop "10x10+${X[$x]}+${Y[$y]}" +repage "PNG32:$out/grub/$1_$k.png"
  done; done; rm "$out/grub/$1.png"
}
slice select '#4F378B'
slice item none  # the same size as select, so that all texts line up
font=$(fc-match -f '%{file}' 'Google Sans Flex')
[[ $font == *GoogleSansFlex* ]] || { echo "Google Sans Flex is not installed" >&2; exit 1; }
# The countdown. GRUB redraws it once a second, so a bar would jump: eight dots that fill up instead.
# GRUB puts a dot of 12 on a circle with radius 72/2 - 12/2 - 1; the ring below has the same places.
magick -size 48x48 xc:none -fill "$ACCENT" -draw 'circle 23.5,23.5 23.5,1' -resize 12x12 "PNG32:$out/grub/dot.png"
ring=(); for i in $(seq 0 7); do ring+=(-draw "$(awk -v i="$i" 'BEGIN { a = i * atan2(0, -1) / 4; x = 144 + 116 * cos(a); y = 144 + 116 * sin(a); printf "circle %.1f,%.1f %.1f,%.1f", x, y, x, y - 22 }')"); done
magick -size 288x288 xc:none -fill '#2B2930' "${ring[@]}" -resize 72x72 "PNG32:$out/grub/ring.png"
mkfont=$(command -v grub2-mkfont || command -v grub-mkfont)
for s in 18 24; do "$mkfont" -s $s -n "Duxova $s" -o "$out/grub/duxova-$s.pf2" "$font"; done

# Installer icon: the logo on a dark tile with an install badge.
python3 - "$logo" "$out/installer/calamares.svg" <<'P'
import re, sys
svg = open(sys.argv[1]).read()
x, y, w, h = map(float, re.search(r'viewBox="([^"]+)"', svg)[1].replace(",", " ").split())
body = svg[re.search(r"<svg[^>]*>", svg).end():svg.rindex("</svg>")]
open(sys.argv[2], "w").write(f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 256 256">
<defs><linearGradient id="tile" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#4F378B"/><stop offset="1" stop-color="#141218"/></linearGradient></defs>
<rect x="8" y="8" width="240" height="240" rx="60" fill="url(#tile)"/>
<g transform="translate(36 32) scale({176 / w:.5f}) translate({-x:g} {-y:g})">{body}</g>
<circle cx="194" cy="194" r="46" fill="#141218"/><circle cx="194" cy="194" r="38" fill="#D0BCFF"/>
<path d="M194 173v32m-14-13 14 14 14-14m-29 23h30" fill="none" stroke="#381E72" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
''')
P

# Installer.
python3 "$here/wm-art.py" "$out/installer"
for f in "$out"/installer/wm-*.svg; do rsvg-convert -w 1200 "$f" -o "${f%.svg}.png"; done
cp "$out/icons/duxova-logo-256.png" "$out/installer/logo.png"
rsvg-convert -h 56 "$here/logo/duxova-wordmark-dark.svg" -o "$out/installer/wordmark.png"
magick -size 900x72 xc:none "$out/installer/wordmark.png" -gravity center -composite "$out/installer/welcome.png"
