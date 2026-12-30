#!/usr/bin/env bash
# Screenshot from inside the guest: QEMU cannot capture a 3D screen. Usage: tests/guest-shot.sh <vm name> <file.jpg>
set -euo pipefail
podman exec duxova-vm python3 /src/tests/vm.py exec --name "$1" 'for r in /run/user/*; do u=$(stat -c %U $r); for d in $(ls $r | grep -xE "wayland-[0-9]+"); do
  rm -f /tmp/shot.jpg; runuser -u $u -- env XDG_RUNTIME_DIR=$r WAYLAND_DISPLAY=$d timeout 8 grim -t jpeg /tmp/shot.jpg > /dev/null 2>&1 && { base64 -w0 /tmp/shot.jpg; exit 0; }
done; done; exit 1' | base64 -d > "$2"
