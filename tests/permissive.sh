#!/usr/bin/env bash
# Let the guest agent into an installed test disk: SELinux only reports there. Usage: tests/permissive.sh <vm name> <disk in out/vm>
set -euo pipefail
vm() { podman exec duxova-vm python3 /src/tests/vm.py "$@" --name "$n"; }
n=$1
vm quit 2> /dev/null || :; sleep 1; podman exec duxova-vm rm -f "/vm/$n.vars"  # else the firmware starts the disk first
vm start --no-gl --mem 2048 --iso /out/Duxova-45-x86_64.iso --disk "/vm/$2"
for _ in $(seq 60); do vm exec true > /dev/null 2>&1 && break; sleep 1; done
vm exec 'mkdir -p /mnt/b; mount /dev/vda2 /mnt/b && sed -i "/^options/ s/$/ enforcing=0/" /mnt/b/loader/entries/*.conf && grep -h ^options /mnt/b/loader/entries/*.conf; umount /mnt/b; sync'
sleep 1; vm quit; sleep 1; podman exec duxova-vm rm -f "/vm/$n.vars"
