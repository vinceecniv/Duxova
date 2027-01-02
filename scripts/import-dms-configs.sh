#!/usr/bin/env bash
# Import the stock compositor configs of Dux Shell into the Duxova skeleton.
# Usage: scripts/import-dms-configs.sh <dux-shell checkout> [terminal]
set -euo pipefail
src=${1:?path to a dux-shell checkout}/core/internal/config/embedded
term=${2:-kitty}
skel=$(cd "$(dirname "$0")/.." && pwd)/packages/duxova/desktop/skel/.config
put() { # put <template> <target>
  install -d "$(dirname "$skel/$2")"
  sed "s/{{TERMINAL_COMMAND}}/$term/g" "$src/$1" > "$skel/$2"
}
put niri.kdl niri/config.kdl
for f in alttab animations binds colors input layout; do put niri-$f.kdl niri/dms/$f.kdl; done
put hyprland.lua hypr/hyprland.lua
for f in animations binds binds-user colors cursor input layout outputs; do put hypr-$f.lua hypr/dms/$f.lua; done
put mango.conf mango/config.conf
for f in animations binds colors layout; do put mango-$f.conf mango/dms/$f.conf; done
# Upstream does not include the window rules for niri, so its settings page would ask for a setup. The files
# dms/windowrules.* are kept: made with `dms config windowrules add`, they let the windows of Dux Shell float.
sed -i 's|^include optional=true "dms/input.kdl"$|&\ninclude optional=true "dms/windowrules.kdl"|' "$skel/niri/config.kdl"
: > "$skel/niri/dms/outputs.kdl"
for f in input outputs; do : > "$skel/mango/dms/$f.conf"; done
put kitty.conf kitty/kitty.conf
sed -i '1a font_family FiraCode Nerd Font Mono' "$skel/kitty/kitty.conf"
# Start colours; Dux Shell replaces both with those of the wallpaper.
put kitty-theme.conf kitty/dank-theme.conf
put kitty-tabs.conf kitty/dank-tabs.conf
cat >> "$skel/kitty/kitty.conf" <<'K'

# Duxova: cursor effects. The cursor leaves a trail when it jumps and fades while it blinks.
# Off: cursor_trail 0
cursor_trail 1
cursor_trail_decay 0.1 0.4
cursor_trail_start_threshold 2
cursor_blink_interval -1 ease-in-out
K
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

# Mod+E: Dux Files. The stock configs leave the key free.
sed -i '0,/^    Mod+Return .*/s||&\n    Mod+E hotkey-overlay-title="Files" { spawn "dfiles"; }|' "$skel/niri/dms/binds.kdl"
printf 'hl.bind("SUPER + E", hl.dsp.exec_cmd("dfiles"))\n' >> "$skel/hypr/dms/binds-user.lua"
printf '# Files\nbind=SUPER,e,spawn,dfiles\n' >> "$skel/mango/dms/binds.conf"

# File dialogs of Dux Files float, as its documentation recommends.
printf '\nwindow-rule {\n    match app-id=r#"^dev\\.duxlabs\\.files\\.chooser$"#\n    open-floating true\n}\n' >> "$skel/niri/config.kdl"
printf '\nhl.window_rule({ match = { class = "^(dev\\\\.duxlabs\\\\.files\\\\.chooser)$" }, float = true })\n' >> "$skel/hypr/hyprland.lua"

# The window of Duxova itself is beside the others: what it opens, such as a browser, then gets a place next to it.
cat >> "$skel/niri/config.kdl" <<'K'

// The window of Duxova itself is beside the others: what it opens, such as a browser, then gets a place next to it.
window-rule {
    match app-id=r#"^dev\.duxlabs\.shell$"# title="^Duxova$"
    open-floating false
    default-column-width { proportion 0.5; }
}

// Firefox asks for the whole screen the first time, and pushes everything else out of sight.
window-rule {
    match app-id=r#"^org\.mozilla\.firefox$"#
    open-maximized-to-edges false
}
K
cat >> "$skel/hypr/hyprland.lua" <<'K'

-- The window of Duxova itself is beside the others: what it opens, such as a browser, then gets a place next to it.
hl.window_rule({ match = { class = "^(dev\\.duxlabs\\.shell)$", title = "^(Duxova)$" }, float = false })
K
cat >> "$skel/mango/config.conf" <<'K'

# The window of Duxova itself is beside the others: what it opens, such as a browser, then gets a place next to it.
window_rule=app_id:^dev\.duxlabs\.shell$,title:^Duxova$,is_floating:0
K
