#!/usr/bin/env bash
# A disk of 60 GB that looks like one with Windows, for the installer. It does not start.
# Runs in the container: podman exec duxova-vm bash /src/tests/windows-disk.sh /vm/windows.qcow2
set -euo pipefail
out=$1; work=$(mktemp -d); raw=$(mktemp -p "$(dirname "$out")"); trap 'rm -rf "$work" "$raw"' EXIT
command -v mkntfs > /dev/null || dnf -qy install ntfsprogs > /dev/null
truncate -s 60G "$raw"
sfdisk -q "$raw" << 'END'
label: gpt
start=2048, size=204800, type=U, name="EFI system partition"
size=32768, type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE
size=100000000, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="Basic data partition"
END
truncate -s 100M "$work/esp"; mkfs.vfat -F32 -n SYSTEM "$work/esp" > /dev/null; echo x > "$work/file"
mmd -i "$work/esp" ::EFI ::EFI/Microsoft ::EFI/Microsoft/Boot
for f in bootmgfw.efi BCD; do mcopy -i "$work/esp" "$work/file" "::EFI/Microsoft/Boot/$f"; done
truncate -s 51200000000 "$work/ntfs"; mkntfs -q -Q -F -L Windows "$work/ntfs" > /dev/null 2>&1
dd if="$work/esp" of="$raw" bs=1M seek=1 conv=notrunc status=none
dd if="$work/ntfs" of="$raw" bs=1M seek=117 conv=notrunc,sparse status=none
qemu-img convert -O qcow2 "$raw" "$out"; echo "$out"
