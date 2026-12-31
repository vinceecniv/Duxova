#!/usr/bin/env bash
# Source packages for Copr, in out/srpms. Usage: build/srpms.sh [package ...]
# Everything an installed system needs; Calamares is for the ISO only and stays out.
set -euo pipefail
cd "$(dirname "$0")/.."; root=$PWD
names=("$@"); [ $# -gt 0 ] || names=(dux-fonts mpv-material-osc pywalfox scroll duxova)
mkdir -p out/srpms
number=$(date -u +%Y%m%d%H%M)
for name in "${names[@]}"; do
  src=out/sources/srpm-$name; rm -rf "$src"; mkdir -p "$src"; cp "packages/$name/$name.spec" "$src/"
  if [ "$name" = duxova ]; then
    tar czf "$src/duxova.tar.gz" --exclude=duxova.spec --exclude=__pycache__ -C packages/duxova .
    scripts/fetch-plugins.sh "$src/plugins.tar.gz"
    # Copr builds from the spec alone, so the number that makes this build newer goes in there.
    sed -i "1i %global build_number $number" "$src/duxova.spec"
  fi
  run=(podman run --rm --security-opt label=disable -v "$root/$src:/build" -v "$root/out/srpms:/srpms" duxova-builder); [ -z "${IN_CONTAINER-}" ] || run=()
  command='cd "$1"; spectool -g -C . "$2".spec > /dev/null; rm -f "$3/$2"-[0-9]*.src.rpm
    rpmbuild -bs --define "_sourcedir $1" --define "_srcrpmdir $3" --define "dist %{nil}" "$2".spec'
  if [ -n "${IN_CONTAINER-}" ]; then bash -euc "$command" _ "$root/$src" "$name" "$root/out/srpms"
  else "${run[@]}" bash -euc "$command" _ /build "$name" /srpms; fi
done
