#!/usr/bin/env bash
# Build one or all packages in containers and collect them in out/repo.
# Usage: build/build-rpms.sh [duxova|scroll|dux-music ...]
set -euo pipefail
cd "$(dirname "$0")/.."; root=$PWD
names=("$@"); [ $# -gt 0 ] || names=(duxova scroll dux-music)
mkdir -p out/repo out/sources
build() {
  local name=$1 src=out/sources/$1; rm -rf "$src"; mkdir -p "$src"
  cp "packages/$name/$name.spec" "$src/"
  if [ "$name" = duxova ]; then
    tar czf "$src/duxova.tar.gz" --exclude=duxova.spec --exclude=__pycache__ -C packages/duxova .
    scripts/fetch-plugins.sh "$src/plugins.tar.gz"
  fi
  podman run --rm -v "$root/$src:/src:ro" -v "$root/out/repo:/repo" duxova-builder bash -euc '
    cp -r /src /build; cd /build
    dnf -q -y builddep '"$name"'.spec >/dev/null
    spectool -g -C . '"$name"'.spec >/dev/null
    rpmbuild -bb --define "_sourcedir /build" --define "_rpmdir /tmp/rpms" --define "build_number '"$(date +%Y%m%d%H%M)"'" '"$name"'.spec
    rm -f /repo/'"$name"'-[0-9]*.rpm; [ '"$name"' != duxova ] || rm -f /repo/duxova-*.rpm
    find /tmp/rpms -name "*.rpm" ! -name "*debug*" -exec cp {} /repo/ \;' > "out/build-$name.log" 2>&1 \
    && echo "built $name" || { echo "FAILED $name, see out/build-$name.log"; return 1; }
}
pids=(); for n in "${names[@]}"; do build "$n" & pids+=($!); done
status=0; for p in "${pids[@]}"; do wait "$p" || status=1; done
[ $status = 0 ] || exit 1
podman run --rm -v "$root/out/repo:/repo" duxova-builder createrepo_c -q /repo
ls out/repo/*.rpm
