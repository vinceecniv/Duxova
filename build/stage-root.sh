#!/usr/bin/bash
# In the builder: install every package into /work/root and configure it.
set -euo pipefail
root=/work/root; releasever=$(rpm -E %fedora)  # that of the builder image
umount -R "$root" 2>/dev/null || :
rm -rf "$root"; mkdir -p "$root"/{proc,sys,dev,run,etc,var,boot/efi}
mount -t proc proc "$root/proc"; mount --rbind /sys "$root/sys"; mount --rbind /dev "$root/dev"; mount -t tmpfs tmpfs "$root/run"
# Only the directories below $root are mounts. The container takes away what is still busy.
trap 'for d in run dev sys proc; do umount -Rl "$root/$d" 2>/dev/null || :; done' EXIT

repos=/tmp/repos; mkdir -p $repos; cp /etc/yum.repos.d/fedora{,-updates,-cisco-openh264}.repo $repos/ 2>/dev/null \
  || cp /usr/share/dnf5/repos.d/fedora{,-updates,-cisco-openh264}.repo $repos/
sed -i '/^\[fedora-cisco-openh264\]/,/^\[/ s/^enabled=.*/enabled=1/' $repos/fedora-cisco-openh264.repo
cp /src/packages/duxova/tools/repos/*.repo $repos/; rm $repos/duxova-local.repo
printf '[duxova-build]\nname=Duxova\nbaseurl=file:///out/repo\ngpgcheck=0\npriority=10\nmetadata_expire=0\n' > $repos/local.repo
lists=(/src/image/packages.txt)
if [ "$CODECS" = 1 ]; then
  lists+=(/src/image/codecs.txt)
  for kind in free nonfree; do
    key=/usr/share/distribution-gpg-keys/rpmfusion/RPM-GPG-KEY-rpmfusion-$kind-fedora-$releasever
    printf '[rpmfusion-%s]\nname=RPM Fusion %s\nbaseurl=https://download1.rpmfusion.org/%s/fedora/releases/%s/Everything/x86_64/os/\ngpgcheck=1\ngpgkey=file://%s\n\n[rpmfusion-%s-updates]\nname=RPM Fusion %s updates\nbaseurl=https://download1.rpmfusion.org/%s/fedora/updates/%s/x86_64/\ngpgcheck=1\ngpgkey=file://%s\nskip_if_unavailable=1\n\n' \
      $kind $kind $kind $releasever "$key" $kind $kind $kind $releasever "$key"
  done > $repos/rpmfusion.repo
fi
want=(); skip=()
while read -r line; do case $line in ''|'#'*) ;; -*) skip+=("${line#-}");; *) want+=("$line");; esac; done < <(cat "${lists[@]}")

# No initramfs or boot entries during the transaction; stage-iso makes its own.
mkdir -p "$root/etc/kernel/install.d"
for f in 50-dracut.install 20-grub.install 51-dracut-rescue.install 90-loaderentry.install; do ln -sf /dev/null "$root/etc/kernel/install.d/$f"; done
mkdir -p "$root/var/cache/libdnf5"; mount --bind /var/cache/libdnf5 "$root/var/cache/libdnf5"
install_() {
  dnf -y --installroot="$root" --releasever=$releasever --setopt=reposdir=$repos --setopt=keepcache=1 \
    --setopt=max_parallel_downloads=10 --setopt=install_weak_deps="$1" --setopt=allow_vendor_change=True \
    --exclude="$(IFS=,; echo "${skip[*]}")" install "${@:2}"
}
# dnf keeps the vendor of an installed package, so ours would hide the updates of anyone else who has it.
ours=$(rpm -qp --qf '%{NAME} %{VENDOR}\n' /out/repo/*.rpm | sed -n 's/ Duxova$//p' | sort -u)
[ -n "$ours" ] || { echo "no packages of ours in out/repo" >&2; exit 1; }
theirs=$(dnf -q --releasever=$releasever --setopt=reposdir=$repos repoquery --arch=x86_64,noarch \
  --qf '%{name} in %{repoid} (%{vendor})\n' $ours | grep -v '(Duxova)$' | sort -u || :)
if [ -n "$theirs" ]; then
  printf 'Also in another repository:\n%s\nStop building it, delete it from out/repo and run build-rpms.sh duxova. See docs/design.md, Vendors.\n' "$theirs" >&2
  exit 1
fi
# The base first, so the scripts of all other packages find a complete system.
install_ True duxova-release filesystem setup bash coreutils glibc-langpack-en systemd rpm dnf5 sed grep gawk findutils util-linux
install_ True "${want[@]}"
umount "$root/var/cache/libdnf5"
# The window managers that are not installed can be added later; see duxova-local.repo.
mkdir -p "$root/usr/share/duxova/packages"; cp /out/repo/duxova-wm-*.rpm "$root/usr/share/duxova/packages/"; createrepo_c -q "$root/usr/share/duxova/packages"
rm -rf "$root/etc/kernel/install.d"/{50-dracut,20-grub,51-dracut-rescue,90-loaderentry}.install

in_root() { chroot "$root" /usr/bin/env -i PATH=/usr/bin:/usr/sbin HOME=/root LANG=C.UTF-8 "$@"; }
in_root systemctl preset-all 2>/dev/null
in_root systemctl --global preset-all 2>/dev/null
in_root systemctl set-default graphical.target
in_root glib-compile-schemas /usr/share/glib-2.0/schemas
cp "$root/usr/share/duxova/plymouthd.conf" "$root/etc/plymouth/plymouthd.conf"
cp "$root/usr/share/duxova/greetd-live.toml" "$root/etc/greetd/config.toml"
# Our settings make Dux Shell see an existing user, who gets "What's new" at the first login.
dms_version=$(in_root rpm -q --qf '%{VERSION}' dms | cut -d. -f1,2)
touch "$root/etc/skel/.config/dms/"{.firstlaunch,".changelog-$dms_version"}
echo duxova > "$root/etc/hostname"; echo 'LANG=en_US.UTF-8' > "$root/etc/locale.conf"
ln -sf ../run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
: > "$root/etc/machine-id"; in_root passwd -l root > /dev/null
# Keep the folders of /var/log: a service that makes its own again gets the wrong SELinux label.
find "$root/var/log" ! -type d -delete
rm -rf "$root"/var/lib/systemd/random-seed "$root"/tmp/* "$root"/var/tmp/*
in_root rpm -qa --qf '%{NAME} %{EVR} %{VENDOR}\n' | sort > /out/packages.list
echo "root ready: $(wc -l < /out/packages.list) packages, $(du -shx "$root" | cut -f1)"
