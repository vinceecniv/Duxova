#!/usr/bin/bash
# In the builder: pack /work/root as a bootable live ISO with a themed GRUB.
set -euo pipefail
root=/work/root; iso=/work/iso; version=$(rpm -E %fedora); label=DUXOVA$version; date=$(date +%Y%m%d)
mountpoint -q "$root/proc" || { mount -t proc proc "$root/proc"; mount --rbind /sys "$root/sys"; mount --rbind /dev "$root/dev"; mount -t tmpfs tmpfs "$root/run"; }
clean() { umount -R "$root/proc" "$root/sys" "$root/dev" "$root/run" 2>/dev/null || :; }; trap clean EXIT
if [ -n "${TEST:-}" ]; then squeeze=() initrd_level=3 suffix=-test; else squeeze=(-zzstd,level=9 -C131072 -Efragments) initrd_level=9 suffix=; fi
rm -rf "$iso"; mkdir -p "$iso"/{LiveOS,EFI/BOOT,boot/grub2}
kver=$(ls "$root/usr/lib/modules" | sort -V | tail -1)
chroot "$root" dracut --force --no-hostonly --no-hostonly-cmdline --kver "$kver" --compress "zstd -$initrd_level -T0" \
  --add "dmsquash-live overlayfs plymouth" --add-drivers "erofs overlay loop virtio_blk virtio_scsi virtio_gpu usb_storage uas sr_mod" --omit "network" /tmp/live.img
mv "$root/tmp/live.img" "$iso/boot/initrd.img"; cp "$root/usr/lib/modules/$kver/vmlinuz" "$iso/boot/vmlinuz"
clean
# SELinux labels go straight into the image; a rootless build cannot set them on files.
mkfs.erofs "${squeeze[@]}" --workers="$(nproc)" --all-time -T"$(date +%s)" \
  --file-contexts="$root/etc/selinux/targeted/contexts/files/file_contexts" "$iso/LiveOS/squashfs.img" "$root" | tail -2

cp -r "$root/usr/share/duxova/grub-theme" "$iso/boot/grub2/theme"
args="root=live:CDLABEL=$label rd.live.image rd.overlay=1 enforcing=0 $(cat "$root/usr/share/duxova/kernel-args")"
check="${args/quiet splash /} rd.live.check plymouth.enable=0"  # as text, or the progress stays behind the splash
[[ $check != *splash* ]]
cat > "$iso/EFI/BOOT/grub.cfg" <<CFG
search --no-floppy --set=root --label $label
set default=0
set timeout=5
loadfont (\$root)/boot/grub2/theme/duxova-24.pf2
loadfont (\$root)/boot/grub2/theme/duxova-18.pf2
set gfxmode=auto
terminal_output gfxterm
set theme=(\$root)/boot/grub2/theme/theme.txt
export theme
menuentry 'Try or install Duxova' --class duxova { set gfxpayload=keep
  linux (\$root)/boot/vmlinuz $args
  initrd (\$root)/boot/initrd.img }
menuentry 'Check this drive, then start' --class duxova { set gfxpayload=keep
  linux (\$root)/boot/vmlinuz $check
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
# What file managers show: Windows reads autorun.inf, GNOME and others .xdg-volume-info.
for size in 16 32 48 256; do rsvg-convert -w $size -h $size /src/packages/duxova/branding/logo/duxova-icon.svg -o /work/icon-$size.png; done
magick /work/icon-{16,32,48,256}.png "$iso/duxova.ico"; cp /work/icon-256.png "$iso/duxova.png"; rm /work/icon-*.png
printf '[autorun]\r\nicon=duxova.ico\r\nlabel=Duxova %s\r\n' "$version" > "$iso/autorun.inf"
printf '[Volume Info]\nName=Duxova %s\nIconFile=duxova.png\n' "$version" > "$iso/.xdg-volume-info"
sed "s/@VERSION@/$version/; s/@DATE@/$(date +%F)/; s/\$/\r/" /src/image/README.txt > "$iso/README.txt"

# The place for an answer file (docs/answers.md), at the end so that the drive check can leave it out.
rm -f /work/answers.img; truncate -s 16M /work/answers.img

name=Duxova-$version-$date-x86_64$suffix.iso
xorriso -as mkisofs -quiet -V "$label" -iso-level 3 -R -J -joliet-long -o "/out/$name.new" \
  -publisher "Duxova" -appid "Duxova $version, built $(date +%F)" -p "Duxova build/build-iso.sh" \
  -append_partition 2 0xef /work/efi.img -appended_part_as_gpt -partition_offset 16 \
  -append_partition 3 "$(python3 -c 'import runpy; print(runpy.run_path("/src/packages/duxova/installer/answers")["PARTITION"])')" /work/answers.img \
  -eltorito-alt-boot -e --interval:appended_partition_2:all:: -no-emul-boot "$iso"
python3 /src/build/implant-md5.py "/out/$name.new"; checkisomd5 "/out/$name.new"
mv "/out/$name.new" "/out/$name"  # a VM may still read the old one
# Only the newest test version stays; a version without -test is left alone.
if [ -n "$suffix" ]; then for old in /out/Duxova-*-test.iso; do [ "$old" = "/out/$name" ] || rm -f "$old" "$old.sha256"; done; fi
(cd /out && sha256sum "$name" > "$name.sha256"); ls -lh "/out/$name"
ln -sfn "$name" "/out/Duxova-$version-x86_64.iso"  # always the newest
