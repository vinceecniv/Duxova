#!/usr/bin/env bash
# Install with an answer file. Usage: tests/answers.sh <FILE.json> [iso|usb] [vm name]
# SECOND=1 gives it a second screen. Needs `tests/run.sh up`. Erases out/vm/<name>.qcow2. Works on a copy of the newest ISO, out/vm/<name>.iso.
set -euo pipefail
cd "$(dirname "$0")/.."; file=$1 kind=${2:-iso} n=${3:-answers}; box="podman exec duxova-vm"
vm() { timeout 40 $box python3 /src/tests/vm.py "$@" --name "$n"; }
vm quit 2> /dev/null || :; sleep 1
cp --reflink=auto -L out/Duxova-45-x86_64.iso "out/vm/$n.iso"
packages/duxova/installer/answers put "out/vm/$n.iso" "$file"
$box sh -c "cd /vm; rm -rf $n.qcow2 $n.vars $n.tpm; qemu-img create -q -f qcow2 $n.qcow2 40G"
vm start --no-gl --tpm --mem 3700 --disk "/vm/$n.qcow2" "--$kind" "/vm/$n.iso" ${SECOND:+--second}
