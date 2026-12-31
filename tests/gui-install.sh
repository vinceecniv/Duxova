#!/usr/bin/env bash
# Encrypted install through the real installer window, by keyboard. Usage: tests/gui-install.sh [vm name]
# Needs `tests/run.sh up`. Erases out/vm/<name>.qcow2. Passphrase "geheim zin 7", password duxova12, user testp.
set -euo pipefail
cd "$(dirname "$0")/.."; n=${1:-soft}; box="podman exec duxova-vm"
vm() { timeout 40 $box python3 /src/tests/vm.py "$@" --name "$n"; }
vm quit 2> /dev/null || :; sleep 2
$box sh -c "cd /vm; rm -rf $n.qcow2 $n.vars $n.tpm; qemu-img create -q -f qcow2 $n.qcow2 40G"
vm start --no-gl --tpm --mem 3700 --disk "/vm/$n.qcow2" --iso /out/Duxova-45-x86_64.iso
for _ in $(seq 40); do vm exec 'pgrep -x calamares' 2> /dev/null | grep -q '[0-9]' && break; sleep 2; done; sleep 9
for _ in 1 2 3 4; do vm key alt-v; sleep 2.5; done
vm click 309 170; sleep 2; vm click 575 460; sleep 1  # erase the disk; the passphrase field
vm type 'geheim zin 7'; vm key tab; vm type 'geheim zin 7'; sleep 2; vm key alt-v; sleep 3
vm type 'Test Persoon'; vm key tab; vm key tab; vm key tab; vm type duxova12; vm key tab; vm type duxova12; sleep 2
vm key alt-v; sleep 3; vm shot /out/shots/gui-install.png; vm key alt-i; sleep 2; vm key alt-i
echo "Installing: about 90 s, then a countdown and a restart. Look at out/shots/gui-install.png."
