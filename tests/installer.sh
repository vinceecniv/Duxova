#!/usr/bin/env bash
# Put our installer files from the source tree in a running live VM and restart the installer. Usage: tests/installer.sh <vm name> [more files]
set -euo pipefail
cd "$(dirname "$0")/.."; vm() { podman exec duxova-vm python3 /src/tests/vm.py "$@" --name "$n"; }
n=$1; b=/usr/share/calamares/branding/duxova
for f in packages/duxova/installer/branding/*.{qml,qss,desc} "${@:2}"; do
  [ -f "$f" ] || continue; t=$(basename "$f")
  vm exec "echo '$(base64 -w0 "$f")' | base64 -d > /run/$t; chmod 644 /run/$t; umount $b/$t 2>/dev/null; mount --bind /run/$t $b/$t" > /dev/null
done
vm exec 'sed -i "s/requiredRam:.*/requiredRam: 2.0/" /etc/calamares/modules/welcome.conf
systemctl stop greetd; loginctl kill-user liveuser 2>/dev/null; sleep 1; rm -f /run/greetd.run; systemctl reset-failed; systemctl start greetd
for i in $(seq 25); do pgrep -x calamares >/dev/null && break; sleep 1; done; sleep 6; pgrep -x calamares > /dev/null'
