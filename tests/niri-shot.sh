#!/usr/bin/env bash
# Screenshot of a niri session or the login screen, with the pointer. Usage: tests/niri-shot.sh <vm name> <file.png> [user, or greeter]
set -euo pipefail
podman exec duxova-vm python3 /src/tests/vm.py exec --name "$1" "u=${3:-testp}; r=/run/user/\$(id -u \$u); s=\$(ls -t \$r/niri*.sock | head -1); rm -f /tmp/s.png
runuser -u \$u -- env XDG_RUNTIME_DIR=\$r NIRI_SOCKET=\$s niri msg action screenshot-screen -d true -p true --path /tmp/s.png; sleep 2; base64 -w0 /tmp/s.png" | base64 -d > "$2"
