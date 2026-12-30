#!/usr/bin/env bash
# Press Next through the installer and photograph each page. Usage: tests/walk.sh <vm name> <pages> [first number]
set -euo pipefail
cd "$(dirname "$0")/.."; vm() { podman exec duxova-vm python3 /src/tests/vm.py "$@" --name "$n"; }
n=$1; first=${3:-1}
for i in $(seq "$first" $((first + $2 - 1))); do
  vm shot "/out/shots/walk-$i.png"; vm key alt-v; sleep "${WAIT:-3}"
done
podman exec duxova-vm bash -c "cd /out/shots; magick montage $(seq -f 'walk-%g.png' -s ' ' "$first" $((first + $2 - 1))) -tile 2x -geometry 900x+6+6 walk.png"
