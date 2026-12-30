#!/usr/bin/env bash
# Boot a snapshot of an installed test VM from the boot menu, make it the system
# again, and check the result. Usage: tests/rollback.sh <vm> <disk in /vm>
# The VM needs tests/permissive.sh first: the guest agent is confined.
set -uo pipefail
cd "$(dirname "$0")/.."; vm=$1 disk=$2
v() { timeout 40 podman exec duxova-vm python3 /src/tests/vm.py "$@" --name "$vm"; }
up() { sleep 12; for _ in $(seq 20); do timeout 4 podman exec duxova-vm timeout 3 python3 /src/tests/vm.py exec true --name "$vm" &>/dev/null && return; sleep 1; done; echo "FAIL: no boot"; exit 1; }
check() { [ "$2" = "$3" ] && echo "ok: $1 ($2)" || { echo "FAIL: $1: '$2', expected '$3'"; bad=1; }; }
bad=0
v quit &>/dev/null; sleep 1; v start --mem 3072 --disk "/vm/$disk"; up
v exec 'grep -q enforcing=0 /proc/cmdline || echo "FAIL: not permissive"'
n=$(v exec 'echo before > /etc/duxova-test; echo home-before > /home/duxova-test; rm -f /usr/share/duxova-test; snapper -c root create -d rollback-test -p; echo after > /etc/duxova-test; echo home-after > /home/duxova-test; touch /usr/share/duxova-test' | tail -1)
v exec "duxova-snapshot sync >/dev/null; sed -i '/^  linux/ {/enforcing=0/! s/\$/ enforcing=0/}' /boot/grub2/duxova-snapshots.cfg; grub2-reboot 'duxova-snapshots>duxova-snapshot-$n'; sync; (sleep 1; systemctl reboot) >/dev/null 2>&1 &"; up
check "snapshot started" "$(v exec 'duxova-snapshot status')" "$n"
check "old file in the snapshot" "$(v exec 'cat /etc/duxova-test')" before
v exec 'for i in $(seq 20); do systemctl is-system-running | grep -qE "running|degraded" && break; sleep 1; done; systemctl is-system-running; systemctl --failed --no-legend; pgrep -c -u greeter niri'
bash tests/guest-shot.sh "$vm" out/shots/snapshot-greeter.jpg &>/dev/null
v exec "duxova-snapshot rollback -y $n 2>&1 | tail -4; sync; (sleep 1; systemctl reboot) >/dev/null 2>&1 &"; up
check "normal system started" "$(v exec 'duxova-snapshot status')" none
check "root" "$(v exec 'findmnt -no FSROOT /')" /root
check "system file went back" "$(v exec 'cat /etc/duxova-test')" before
check "new system file gone" "$(v exec 'ls /usr/share/duxova-test 2>/dev/null | wc -l')" 0
check "home untouched" "$(v exec 'cat /home/duxova-test')" home-after
v exec 'for i in $(seq 20); do systemctl is-system-running | grep -qE "running|degraded" && break; sleep 1; done; systemctl is-system-running; systemctl --failed --no-legend; snapper list'
exit $bad
