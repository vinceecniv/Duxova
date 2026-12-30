#!/usr/bin/env bash
# VM tests, rootless with KVM. WINDOW=1 shows the VM on the desktop (after `down`), NO_GL=1 takes its 3D away.
# Usage: tests/run.sh up | live | install [wm] [luks] | boot | sh <cmd> | shot <name> | key ... | type ... | down
set -euo pipefail
cd "$(dirname "$0")/.."; mkdir -p out/shots out/vm
box=duxova-vm; vm() { podman exec "$box" python3 /src/tests/vm.py "$@"; }
sh_() { vm exec --name vm "$@"; }
up() { podman container exists $box || podman run -d --name $box --device /dev/kvm $([ -e /dev/dri/renderD128 ] && echo --device /dev/dri/renderD128) --security-opt label=disable ${WINDOW:+-v "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY:/run/host-wayland" -e WAYLAND_DISPLAY=/run/host-wayland -e XDG_RUNTIME_DIR=/tmp -e GDK_BACKEND=wayland} -v "$PWD:/src:ro" -v "$PWD/out:/out" -v "$PWD/out/vm:/vm" duxova-builder sleep infinity >/dev/null; }
wait_agent() { for _ in $(seq "${1:-90}"); do sh_ true >/dev/null 2>&1 && return 0; sleep 1; done; echo "guest agent did not answer" >&2; vm shot --name vm /out/shots/timeout.png || :; return 1; }
shot() { vm shot --name vm "/out/shots/$1.png"; }
stop() { vm quit --name vm 2>/dev/null || :; sleep 1; }
start_live() { up; stop; rm -f out/vm/vm.vars; [ -f out/vm/disk.qcow2 ] || podman exec $box qemu-img create -q -f qcow2 /vm/disk.qcow2 40G; vm start --name vm ${NO_GL:+--no-gl} ${WINDOW:+--window} --iso /out/Duxova-45-x86_64.iso --disk /vm/disk.qcow2; }
case ${1:-} in
  up) up;;
  live) start_live;;
  install)
    rm -f out/vm/disk.qcow2; start_live; wait_agent
    sh_ "/usr/bin/true; base64 -d > /run/install.sh <<< '$(base64 -w0 tests/install.sh)'; bash /run/install.sh ${2:-niri} ${3:-plain} > /run/install.log 2>&1; r=\$?; tail -n ${LINES_:-25} /run/install.log; exit \$r";;
  boot) up; stop; vm start --name vm ${NO_GL:+--no-gl} ${WINDOW:+--window} --disk /vm/disk.qcow2;;
  wait) wait_agent "${2:-90}";;
  sh) shift; sh_ "$@";;
  shot) shot "$2";;
  key|type) a=$1; shift; vm "$a" --name vm "$@";;
  down) stop; podman rm -f -t 1 $box >/dev/null;;
  *) sed -n 2,3p "$0"; exit 1;;
esac
