#!/usr/bin/bash
# Unattended install in the live session: does what Calamares does with our
# configuration, then runs the same finish-install. Erases /dev/vda.
set -euo pipefail
wm=$1 mode=$2 disk=/dev/vda t=/mnt/target
findmnt -no SOURCE / | grep -q "$disk" && exit 1
wipefs -qa $disk
sfdisk -q $disk <<< $'label: gpt\nsize=600M,type=U\nsize=2G,type=L\ntype=L'
udevadm settle
mkfs.vfat -F32 ${disk}1 >/dev/null; mkfs.ext4 -qF ${disk}2; root=${disk}3
if [ "$mode" = luks ]; then
  echo -n duxova | cryptsetup luksFormat -q --type luks2 ${disk}3 -; echo -n duxova | cryptsetup open ${disk}3 luks-test -; root=/dev/mapper/luks-test
fi
mkfs.btrfs -qf $root; mkdir -p $t; mount $root $t
python3 - <<'P' > /run/subvols
import yaml
c = yaml.safe_load(open("/etc/calamares/modules/mount.conf"))
for s in c["btrfsSubvolumes"]: print(s["mountPoint"], s["subvolume"].lstrip("/"))
P
while read -r _ s; do btrfs -q subvolume create $t/$s; done < /run/subvols; umount $t
uuid=$(blkid -s UUID -o value $root); : > /run/fstab
while read -r m s; do mkdir -p $t$m; mount -o subvol=$s,compress=zstd:1,noatime $root $t$m; echo "UUID=$uuid $m btrfs subvol=/$s,compress=zstd:1,noatime 0 0" >> /run/fstab; done < /run/subvols
mkdir -p $t/boot; mount ${disk}2 $t/boot; mkdir -p $t/boot/efi; mount ${disk}1 $t/boot/efi
echo "UUID=$(blkid -s UUID -o value ${disk}2) /boot ext4 defaults 0 2" >> /run/fstab
echo "UUID=$(blkid -s UUID -o value ${disk}1) /boot/efi vfat umask=0077,shortname=winnt 0 2" >> /run/fstab
rsync -aHAXS --exclude=/proc/* --exclude=/sys/* --exclude=/dev/* --exclude=/run/* /run/duxova/rootfs/ $t/
for d in proc sys dev; do mount --rbind /$d $t/$d; mount --make-rslave $t/$d; done
mount -t tmpfs tmpfs $t/run; mkdir -p $t/run/udev; mount --bind /run/udev $t/run/udev
cp /run/fstab $t/etc/fstab
[ "$mode" != luks ] || echo "luks-$(blkid -s UUID -o value ${disk}3) UUID=$(blkid -s UUID -o value ${disk}3) none" > $t/etc/crypttab
chroot $t systemd-machine-id-setup
chroot $t useradd -m -G wheel,greeter tester; echo tester:tester | chroot $t chpasswd
chroot $t /usr/libexec/duxova/finish-install "$wm"
sync; umount -R $t || umount -Rl $t
