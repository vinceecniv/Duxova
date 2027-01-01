#!/usr/bin/env bash
# Boot what tests/gui-install.sh installed, unlock, log in and open the guest agent. Usage: tests/gui-boot.sh [vm name]
# SECOND=1 gives it a second screen, PORT=1 a USB port for `vm.py plug`. WINDOW=1 shows it, when `tests/run.sh up` had that too. SELinux only reports from then on, because it stops the guest agent.
set -euo pipefail
cd "$(dirname "$0")/.."; n=${1:-soft}
vm() { timeout 40 podman exec duxova-vm python3 /src/tests/vm.py "$@" --name "$n"; }
vm quit 2> /dev/null || :; sleep 3
podman exec duxova-vm rm -f "/vm/$n.vars"  # after a boot from the ISO the disk does not start with the old ones
vm start --tpm ${WINDOW:+--window} --mem 2800 --disk "/vm/$n.qcow2" ${SECOND:+--second} ${PORT:+--port}; sleep 9
vm key ret; sleep 11  # the boot menu shows, and waits, after a start that was cut short
vm type 'geheim zin 7'; vm key ret; sleep 24
vm key ctrl-a backspace; vm type duxova12; vm key ret; sleep 14
vm key meta_l-t; sleep 6; vm type 'sudo setenforce 0'; vm key ret; sleep 3; vm type duxova12; vm key ret; sleep 2
vm exec getenforce
