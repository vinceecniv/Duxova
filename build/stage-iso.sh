#!/usr/bin/bash
# In the builder: pack /work/root as a bootable live ISO with a themed GRUB.
set -euo pipefail
root=/work/root; iso=/work/iso; label=DUXOVA45
mountpoint -q "$root/proc" || { mount -t proc proc "$root/proc"; mount --rbind /sys "$root/sys"; mount --rbind /dev "$root/dev"; mount -t tmpfs tmpfs "$root/run"; }
clean() { umount -R "$root/proc" "$root/sys" "$root/dev" "$root/run" 2>/dev/null || :; }; trap clean EXIT
rm -rf "$iso"; mkdir -p "$iso"/{LiveOS,EFI/BOOT,boot/grub2}
kver=$(ls "$root/usr/lib/modules" | sort -V | tail -1)
chroot "$root" dracut --force --no-hostonly --no-hostonly-cmdline --kver "$kver" --compress "zstd -9 -T0" \
  --add "dmsquash-live overlayfs plymouth" --add-drivers "erofs overlay loop virtio_blk virtio_scsi virtio_gpu usb_storage uas sr_mod" --omit "network" /tmp/live.img
mv "$root/tmp/live.img" "$iso/boot/initrd.img"; cp "$root/usr/lib/modules/$kver/vmlinuz" "$iso/boot/vmlinuz"
clean
# SELinux labels go straight into the image; a rootless build cannot set them on files.
mkfs.erofs -zzstd,level=9 -C131072 -Efragments --workers="$(nproc)" --all-time -T"$(date +%s)" \
  --file-contexts="$root/etc/selinux/targeted/contexts/files/file_contexts" "$iso/LiveOS/squashfs.img" "$root" | tail -2

cp -r "$root/usr/share/duxova/grub-theme" "$iso/boot/grub2/theme"
args="root=live:CDLABEL=$label rd.live.image rd.overlay=1 enforcing=0 $(cat "$root/usr/share/duxova/kernel-args")"
cat > "$iso/EFI/BOOT/grub.cfg" <<CFG
search --no-floppy --set=root --label $label
set default=0
set timeout=8
loadfont (\$root)/boot/grub2/theme/duxova-24.pf2
loadfont (\$root)/boot/grub2/theme/duxova-18.pf2
set gfxmode=auto
terminal_output gfxterm
set theme=(\$root)/boot/grub2/theme/theme.txt
export theme
menuentry 'Try or install Duxova' --class duxova { set gfxpayload=keep
  linux (\$root)/boot/vmlinuz $args
  initrd (\$root)/boot/initrd.img }
menuentry 'Safe graphics' --class duxova { set gfxpayload=keep
  linux (\$root)/boot/vmlinuz $args nomodeset
  initrd (\$root)/boot/initrd.img }
menuentry 'Firmware settings' { fwsetup }
CFG
pick() { find "$root/usr/lib/efi/$1" -name "$2" | sort -V | tail -1; }
cp "$(pick shim BOOTX64.EFI)" "$iso/EFI/BOOT/BOOTX64.EFI"; cp "$(pick shim mmx64.efi)" "$iso/EFI/BOOT/mmx64.efi"
cp "$(pick grub2 grubx64.efi)" "$iso/EFI/BOOT/grubx64.efi"
truncate -s 16M /work/efi.img; mkfs.vfat -n EFIBOOT /work/efi.img > /dev/null
mcopy -s -i /work/efi.img "$iso/EFI" ::/
name=Duxova-$(rpm -E %fedora)-x86_64.iso
xorriso -as mkisofs -quiet -V "$label" -iso-level 3 -R -J -joliet-long -o "/out/$name.new" \
  -append_partition 2 0xef /work/efi.img -appended_part_as_gpt -partition_offset 16 \
  -eltorito-alt-boot -e --interval:appended_partition_2:all:: -no-emul-boot "$iso"
mv "/out/$name.new" "/out/$name"  # a VM may still read the old one
(cd /out && sha256sum "$name" > "$name.sha256"); ls -lh "/out/$name"
