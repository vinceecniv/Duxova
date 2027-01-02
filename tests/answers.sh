#!/usr/bin/env bash
# Install with an answer file. Usage: tests/answers.sh <FILE.json> [iso|usb] [vm name]
# SECOND=1 gives it a second screen, SIZE=1920x1080 a larger one, SEAL=1 encrypts the answers and prints the code. Needs `tests/run.sh up`. Erases out/vm/<name>.qcow2. Works on a copy of the newest ISO, out/vm/<name>.iso.
set -euo pipefail
cd "$(dirname "$0")/.."; file=$1 kind=${2:-iso} n=${3:-answers}; box="podman exec duxova-vm"
vm() { timeout 40 $box python3 /src/tests/vm.py "$@" --name "$n"; }
vm quit 2> /dev/null || :; sleep 1
cp --reflink=auto -L out/Duxova-45-x86_64.iso "out/vm/$n.iso"
if [ -n "${SEAL:-}" ]; then  # needs python3-cryptography, which the builder has
  podman run --rm --security-opt label=disable -v "$PWD:/src" -v "$(realpath "$(dirname "$file")"):/answers:ro" duxova-builder \
    /src/packages/duxova/installer/answers seal "/src/out/vm/$n.iso" "/answers/$(basename "$file")"
else packages/duxova/installer/answers put "out/vm/$n.iso" "$file"; fi
$box sh -c "cd /vm; rm -rf $n.qcow2 $n.vars $n.tpm; qemu-img create -q -f qcow2 $n.qcow2 40G"
vm start --no-gl --tpm --mem 3700 --disk "/vm/$n.qcow2" "--$kind" "/vm/$n.iso" ${SECOND:+--second} ${SIZE:+--size "$SIZE"}
