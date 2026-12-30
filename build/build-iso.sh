#!/usr/bin/env bash
# Build the Duxova live ISO, rootless. Usage: [CODECS=0] build/build-iso.sh [root|iso|all]
#   root: install the packages into out/rootfs volume   iso: pack it
set -euo pipefail
{  # read all of it before it starts, so that an edit meanwhile does no harm
cd "$(dirname "$0")/.."; stage=${1:-all}
mkdir -p out
podman volume exists duxova-root || podman volume create duxova-root > /dev/null
podman volume exists duxova-dnf || podman volume create duxova-dnf > /dev/null
run() { podman run --rm --cap-add=SYS_ADMIN,MKNOD --security-opt label=disable --security-opt seccomp=unconfined \
  -v duxova-root:/work -v duxova-dnf:/var/cache/libdnf5 -v "$PWD:/src:ro" -v "$PWD/out:/out" \
  -e CODECS="${CODECS:-1}" duxova-builder bash "/src/build/$1"; }
[ "$stage" = iso ] || run stage-root.sh
[ "$stage" = root ] || run stage-iso.sh
exit; }
