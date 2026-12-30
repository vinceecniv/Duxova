#!/usr/bin/bash
# In the builder: install every package into /work/root and configure it.
set -euo pipefail
root=/work/root; releasever=45
umount -R "$root" 2>/dev/null || :
rm -rf "$root"; mkdir -p "$root"/{proc,sys,dev,run,etc,var,boot/efi}
mount -t proc proc "$root/proc"; mount --rbind /sys "$root/sys"; mount --rbind /dev "$root/dev"; mount -t tmpfs tmpfs "$root/run"
trap 'umount -R "$root" 2>/dev/null || umount -Rl "$root"' EXIT

repos=/tmp/repos; mkdir -p $repos; cp /etc/yum.repos.d/fedora{,-updates,-cisco-openh264}.repo $repos/ 2>/dev/null \
  || cp /usr/share/dnf5/repos.d/fedora{,-updates,-cisco-openh264}.repo $repos/
sed -i '/^\[fedora-cisco-openh264\]/,/^\[/ s/^enabled=.*/enabled=1/' $repos/fedora-cisco-openh264.repo
cp /src/packages/duxova/tools/repos/*.repo $repos/
printf '[duxova-local]\nname=Duxova\nbaseurl=file:///out/repo\ngpgcheck=0\npriority=10\nmetadata_expire=0\n' > $repos/local.repo
lists=(/src/image/packages.txt)
if [ "$CODECS" = 1 ]; then
  lists+=(/src/image/codecs.txt)
  for kind in free nonfree; do
    printf '[rpmfusion-%s]\nname=RPM Fusion %s\nbaseurl=https://download1.rpmfusion.org/%s/fedora/releases/%s/Everything/x86_64/os/\ngpgcheck=0\n\n[rpmfusion-%s-updates]\nname=RPM Fusion %s updates\nbaseurl=https://download1.rpmfusion.org/%s/fedora/updates/%s/x86_64/\ngpgcheck=0\nskip_if_unavailable=1\n\n' \
      $kind $kind $kind $releasever $kind $kind $kind $releasever
  done > $repos/rpmfusion.repo
fi
want=(); skip=()
while read -r line; do case $line in ''|'#'*) ;; -*) skip+=("${line#-}");; *) want+=("$line");; esac; done < <(cat "${lists[@]}")

# No initramfs or boot entries during the transaction; stage-iso makes its own.
mkdir -p "$root/etc/kernel/install.d"
for f in 50-dracut.install 20-grub.install 51-dracut-rescue.install 90-loaderentry.install; do ln -sf /dev/null "$root/etc/kernel/install.d/$f"; done
mkdir -p "$root/var/cache/libdnf5"; mount --bind /var/cache/libdnf5 "$root/var/cache/libdnf5"
dnf -y --installroot="$root" --releasever=$releasever --setopt=reposdir=$repos --setopt=keepcache=1 \
  --setopt=max_parallel_downloads=10 --setopt=install_weak_deps=True --setopt=allow_vendor_change=True \
  --exclude="$(IFS=,; echo "${skip[*]}")" install "${want[@]}"
umount "$root/var/cache/libdnf5"
rm -rf "$root/etc/kernel/install.d"/{50-dracut,20-grub,51-dracut-rescue,90-loaderentry}.install

in_root() { chroot "$root" /usr/bin/env -i PATH=/usr/bin:/usr/sbin HOME=/root LANG=C.UTF-8 "$@"; }
in_root systemctl preset-all 2>/dev/null
in_root systemctl --global preset-all 2>/dev/null
in_root systemctl set-default graphical.target
in_root glib-compile-schemas /usr/share/glib-2.0/schemas
in_root plymouth-set-default-theme duxova
cp "$root/usr/share/duxova/greetd-live.toml" "$root/etc/greetd/config.toml"
echo duxova > "$root/etc/hostname"; echo 'LANG=en_US.UTF-8' > "$root/etc/locale.conf"
ln -sf ../run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
: > "$root/etc/machine-id"; in_root passwd -l root > /dev/null
rm -rf "$root"/var/log/* "$root"/var/lib/systemd/random-seed "$root"/tmp/* "$root"/var/tmp/*
in_root rpm -qa --qf '%{NAME} %{EVR} %{VENDOR}\n' | sort > /out/packages.list
echo "root ready: $(wc -l < /out/packages.list) packages, $(du -shx "$root" | cut -f1)"
