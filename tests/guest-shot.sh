#!/usr/bin/env bash
# Screenshot from inside the guest: QEMU cannot capture a 3D screen. Usage: tests/guest-shot.sh <vm name> <file.jpg>
set -euo pipefail
podman exec duxova-vm python3 /src/tests/vm.py exec --name "$1" 'd=$(ls /run/user/1000 | grep -xE "wayland-[0-9]+" | tail -1); cd /tmp; runuser -u liveuser -- env XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=$d timeout 8 grim -t jpeg /tmp/shot.jpg >&2 && base64 -w0 /tmp/shot.jpg; rm -f /tmp/shot.jpg' | base64 -d > "$2"
