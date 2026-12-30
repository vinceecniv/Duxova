#!/usr/bin/env bash
# Import the stock compositor configs of Dux Shell into the Duxova skeleton.
# Usage: scripts/import-dms-configs.sh <dux-shell checkout> [terminal]
set -euo pipefail
src=${1:?path to a dux-shell checkout}/core/internal/config/embedded
term=${2:-ghostty}
skel=$(cd "$(dirname "$0")/.." && pwd)/packages/duxova/desktop/skel/.config
put() { # put <template> <target>
  install -d "$(dirname "$skel/$2")"
  sed "s/{{TERMINAL_COMMAND}}/$term/g" "$src/$1" > "$skel/$2"
}
put niri.kdl niri/config.kdl
for f in alttab animations binds colors input layout; do put niri-$f.kdl niri/dms/$f.kdl; done
put hyprland.lua hypr/hyprland.lua
for f in animations binds binds-user colors cursor input layout outputs windowrules; do put hypr-$f.lua hypr/dms/$f.lua; done
put mango.conf mango/config.conf
for f in animations binds colors layout; do put mango-$f.conf mango/dms/$f.conf; done
for f in outputs windowrules; do : > "$skel/niri/dms/$f.kdl"; done
for f in input outputs windowrules; do : > "$skel/mango/dms/$f.conf"; done
put ghostty.conf ghostty/config
# DMS runs as a systemd user service in Duxova, not from the compositor config.
sed -i 's/^exec_once=dms run$/# dms.service is started by mango-session.target (see duxova-desktop)/' "$skel/mango/config.conf"

# Duxova default: Bibata cursors.
printf '%s\n' 'cursor {' '    xcursor-theme "Bibata-Modern-Classic"' '    xcursor-size 24' '}' > "$skel/niri/dms/cursor.kdl"
printf '%s\n' 'cursor_theme=Bibata-Modern-Classic' 'cursor_size=24' > "$skel/mango/dms/cursor.conf"

# Mod+Period: emoji picker. Niri's stock use of the key moves to Mod+Shift+Period.
emoji='dms ipc call emojiPicker toggle'
sed -i 's|^    Mod+Period { expel-window-from-column; }|    Mod+Shift+Period { expel-window-from-column; }\n    Mod+Period hotkey-overlay-title="Emoji Picker" { spawn "dms" "ipc" "call" "emojiPicker" "toggle"; }|' "$skel/niri/dms/binds.kdl"
printf 'hl.bind("SUPER + period", hl.dsp.exec_cmd("%s"))\n' "$emoji" >> "$skel/hypr/dms/binds-user.lua"
printf '# Emoji Picker\nbind=SUPER,period,spawn,%s\n' "$emoji" >> "$skel/mango/dms/binds.conf"

# File dialogs of Dux Files float, as its documentation recommends.
printf '\nwindow-rule {\n    match app-id=r#"^dev\\.duxlabs\\.files\\.chooser$"#\n    open-floating true\n}\n' >> "$skel/niri/config.kdl"
printf '\nhl.window_rule({ match = { class = "^(dev\\\\.duxlabs\\\\.files\\\\.chooser)$" }, float = true })\n' >> "$skel/hypr/hyprland.lua"
