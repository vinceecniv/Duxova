#!/usr/bin/env bash
# Render every Duxova image from the logo SVG. Usage: render.sh <output dir>
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); out=${1:?output dir}
logo=$here/icons/duxova-logo.svg
BG=#141218 ACCENT=#D0BCFF
mkdir -p "$out"/{plymouth,grub/icons,backgrounds,icons,installer}

rsvg-convert -h 512 "$logo" -o "$out/icons/duxova-logo.png"
for s in 48 128 256; do rsvg-convert -w $s -h $s "$logo" -o "$out/icons/duxova-logo-$s.png"; done

# Wallpaper: two soft glows on the surface color, no logo.
magick -size 1920x1080 xc:"$BG" \
  \( -size 1920x1080 -define gradient:center=300,1000 -define gradient:radii=1500,1100 radial-gradient:'#4F378B'-black \) -compose screen -composite \
  \( -size 1920x1080 -define gradient:center=1750,60 -define gradient:radii=1100,800 radial-gradient:'#5B3A4E'-black \) -compose screen -composite \
  -resize 3840x2160 -attenuate 0.04 +noise Gaussian -quality 92 "$out/backgrounds/duxova.jpg"

# Plymouth (two-step): logo as watermark, arc spinner as throbber.
rsvg-convert -h 180 "$logo" -o "$out/plymouth/watermark.png"
for i in $(seq 0 35); do
  n=$(printf '%04d' $((i + 1)))
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48"><circle cx="24" cy="24" r="19" fill="none" stroke="#2B2930" stroke-width="4"/><g transform="rotate(%d 24 24)"><path d="M24 5 A19 19 0 0 1 43 24" fill="none" stroke="%s" stroke-width="4" stroke-linecap="round"/></g></svg>' $((i * 10)) "$ACCENT" \
    | rsvg-convert -o "$out/plymouth/throbber-$n.png"
done
cp "$out/plymouth/throbber-0001.png" "$out/plymouth/animation-0001.png"
svg() { rsvg-convert -o "$out/plymouth/$1.png"; }
echo '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="48"><rect x="1" y="1" width="318" height="46" rx="23" fill="#211F26" stroke="#D0BCFF" stroke-width="2"/></svg>' | svg entry
echo '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><circle cx="5" cy="5" r="4.5" fill="#E6E0E9"/></svg>' | svg bullet
echo '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="34"><path d="M7 15V10a7 7 0 0 1 14 0v5" fill="none" stroke="#D0BCFF" stroke-width="3"/><rect x="3" y="15" width="22" height="17" rx="5" fill="#D0BCFF"/></svg>' | svg lock
echo '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28"><path d="M14 3 L25 15 H19 V21 H9 V15 H3Z M9 23h10v3H9z" fill="#F2B8B5"/></svg>' | svg capslock
echo '<svg xmlns="http://www.w3.org/2000/svg" width="28" height="20"><rect x="1" y="1" width="26" height="18" rx="4" fill="none" stroke="#CAC4D0" stroke-width="2"/><path d="M6 7h16M6 12h16" stroke="#CAC4D0" stroke-width="2" stroke-dasharray="3 2"/></svg>' | svg keyboard

# GRUB: flat background with the logo, rounded selection as a 9-slice.
magick -size 1920x1080 xc:"$BG" \( "$out/icons/duxova-logo.png" -resize x190 \) -gravity north -geometry +0+150 -composite -depth 8 "PNG24:$out/grub/background.png"
slice() { # slice <name> <fill>
  magick -size 48x48 xc:none -fill "$2" -draw 'roundrectangle 0,0 47,47 16,16' "$out/grub/$1.png"
  local x y; declare -A X=([w]=0 [c]=16 [e]=32) Y=([n]=0 [c]=16 [s]=32)
  for y in n c s; do for x in w c e; do
    k=$y$x; case $k in cc) k=c;; nc) k=n;; sc) k=s;; cw) k=w;; ce) k=e;; esac
    magick "$out/grub/$1.png" -crop "16x16+${X[$x]}+${Y[$y]}" +repage "PNG32:$out/grub/$1_$k.png"
  done; done; rm "$out/grub/$1.png"
}
slice select '#4F378B'
slice bar '#2B2930'
slice fill "$ACCENT"
font=$(fc-match -f '%{file}' 'Inter:style=Regular')
mkfont=$(command -v grub2-mkfont || command -v grub-mkfont)
for s in 18 24; do "$mkfont" -s $s -n "Duxova $s" -o "$out/grub/duxova-$s.pf2" "$font"; done

# Installer.
cp "$out/icons/duxova-logo-256.png" "$out/installer/logo.png"
magick -size 900x360 xc:none \( "$out/icons/duxova-logo.png" -resize x300 \) -gravity center -composite "$out/installer/welcome.png"
