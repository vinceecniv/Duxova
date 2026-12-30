#!/usr/bin/env bash
# Which window managers show Dux Shell in a VM without 3D (GL=1: with 3D)? Needs `tests/run.sh up`. Screenshots: out/shots/no3d-<wm>.png
set -euo pipefail
cd "$(dirname "$0")/.."; vm() { podman exec duxova-vm python3 /src/tests/vm.py "$@" --name soft; }
pre=no3d; [ "${GL:-}" != 1 ] || pre=gl3d
trap 'vm quit 2>/dev/null || :' EXIT
podman exec duxova-vm rm -f /vm/soft.vars; vm start $([ "${GL:-}" = 1 ] || echo --no-gl) --mem 3072 --iso /out/Duxova-45-x86_64.iso
for _ in $(seq 60); do vm exec true > /dev/null 2>&1 && break; sleep 1; done
vm exec 'rpm -q egl-utils systemd-pam; eglinfo -B -p gbm 2>/dev/null | grep -im1 renderer'
declare -A run=([niri]=niri-session [hyprland]=Hyprland [mango]=mango [sway]=sway [labwc]=labwc [scroll]=scroll [miracle]=miracle-wm [umbriel]=start-umbriel)
for wm in "${@:-niri hyprland mango sway labwc scroll miracle umbriel}"; do for w in $wm; do
  vm exec "systemctl stop greetd; loginctl kill-user liveuser 2>/dev/null; sleep 1; rm -f /run/greetd.run; systemctl reset-failed; sed -i '/initial_session/,/^\$/ s|^command = .*|command = \"${run[$w]}\"|' /etc/greetd/config.toml; systemctl start greetd" > /dev/null 2>&1 || :
  sleep ${WAIT:-14}; vm shot /out/shots/$pre-$w.png
  colours=$(podman exec duxova-vm magick /out/shots/$pre-$w.png -format %k info:)
  echo "$w: $colours colours; running: $(vm exec "ps -o comm= -u liveuser | grep -iE '^(niri|hyprland|mango|sway|labwc|scroll|miracle-wm|umbriel|dms)\$' | sort -u | tr '\n' ' '" || :)"
  [ -z "${LOG:-}" ] || vm exec "journalctl -b --no-pager _UID=1000 | grep -iE 'mir|error|egl|fail' | tail -${LOG} | cut -c1-220" || :
done; done
