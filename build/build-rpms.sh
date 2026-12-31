#!/usr/bin/env bash
# Build one or all packages in containers and collect them in out/repo.
# Usage: build/build-rpms.sh [duxova|dux-fonts|scroll|mpv-material-osc|pywalfox|calamares ...]
set -euo pipefail
{  # read all of it before it starts, so that an edit meanwhile does no harm
cd "$(dirname "$0")/.."; root=$PWD
names=("$@"); [ $# -gt 0 ] || { "$0" dux-fonts > /dev/null; names=(duxova scroll mpv-material-osc pywalfox calamares); }
mkdir -p out/repo out/sources
# Fedora's Calamares plus our patches. Only the live image uses it.
calamares() {
  podman run --rm --security-opt label=disable -v "$root/packages/calamares:/patches:ro" -v "$root/out/repo:/repo" duxova-builder bash -euc '
    mkdir /build; cd /build; dnf -qy download --srpm --enablerepo=fedora-source,updates-source calamares
    rpm2cpio calamares-*.src.rpm | cpio -idm --quiet; cp /patches/*.patch .
    n=9100; for p in $(ls -r /patches/*.patch); do sed -i "0,/^Patch/s||Patch$((--n)): $(basename "$p")\\nPatch|" calamares.spec; done  # each goes before the last one
    sed -i "s/^\(Release: *[0-9]*\)%/\1.1%/" calamares.spec; grep -E "^(Release|Patch)" calamares.spec
    dnf -qy builddep calamares.spec > /dev/null
    rpmbuild -bb --define "_sourcedir /build" --define "_rpmdir /tmp/rpms" --define "_smp_build_ncpus 6" calamares.spec
    rm -f /repo/calamares-*.rpm
    find /tmp/rpms -name "*.rpm" ! -name "*debug*" ! -name "*devel*" -exec cp {} /repo/ \;' > out/build-calamares.log 2>&1 \
    && echo "built calamares" || { echo "FAILED calamares, see out/build-calamares.log"; return 1; }
}
build() {
  local name=$1 src=out/sources/$1; rm -rf "$src"; mkdir -p "$src"
  cp "packages/$name/$name.spec" "$src/"
  if [ "$name" = duxova ]; then
    tar czf "$src/duxova.tar.gz" --exclude=duxova.spec --exclude=__pycache__ -C packages/duxova .
    scripts/fetch-plugins.sh "$src/plugins.tar.gz"
  fi
  podman run --rm --security-opt label=disable -v "$root/$src:/src:ro" -v "$root/out/repo:/repo" duxova-builder bash -euc '
    cp -r /src /build; cd /build
    dnf -q -y builddep --repofrompath=duxova-local,/repo --setopt=duxova-local.gpgcheck=0 '"$name"'.spec >/dev/null
    spectool -g -C . '"$name"'.spec >/dev/null
    rpmbuild -bb --define "_sourcedir /build" --define "_rpmdir /tmp/rpms" --define "build_number '"$(date +%Y%m%d%H%M)"'" '"$name"'.spec
    rm -f /repo/'"$name"'-[0-9]*.rpm; [ '"$name"' != duxova ] || rm -f /repo/duxova-*.rpm
    find /tmp/rpms -name "*.rpm" ! -name "*debug*" -exec cp {} /repo/ \;' > "out/build-$name.log" 2>&1 \
    && echo "built $name" || { echo "FAILED $name, see out/build-$name.log"; return 1; }
}
pids=(); for n in "${names[@]}"; do { if [ "$n" = calamares ]; then calamares; else build "$n"; fi; } & pids+=($!); done
status=0; for p in "${pids[@]}"; do wait "$p" || status=1; done
# Also when one failed: the others have changed.
podman run --rm --security-opt label=disable -v "$root/out/repo:/repo" duxova-builder createrepo_c -q /repo
[ $status = 0 ] || exit 1
ls out/repo/*.rpm
exit; }
