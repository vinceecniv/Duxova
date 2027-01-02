%global debug_package %{nil}
# Follows the Fedora it is built on; nothing else carries the number.
%global fedora_release %{fedora}

Name:           duxova
Version:        %{fedora_release}.0.1
Release:        %{?build_number}%{!?build_number:1}%{?dist}
Summary:        Duxova, a desktop distribution around Dux Shell
License:        MIT AND GPL-3.0-or-later
Vendor:         Duxova
URL:            https://github.com/duxova/duxova
Source0:        duxova.tar.gz
Source1:        plugins.tar.gz
BuildArch:      noarch
BuildRequires:  ImageMagick librsvg2-tools grub2-tools-extra google-sans-flex-fonts fontconfig
BuildRequires:  systemd-rpm-macros desktop-file-utils python3 qt6-linguist
BuildRequires:  python3-fonttools python3-pyyaml python3-cryptography google-noto-sans-cjk-vf-fonts

%description
%{summary}.

%package release
Summary:        Duxova release files
Provides:       system-release = %{fedora_release}
Provides:       system-release(%{fedora_release})
Provides:       generic-release-variant = %{fedora_release}
Conflicts:      fedora-release fedora-release-common fedora-release-identity generic-release generic-release-common
Requires:       fedora-repos(%{fedora_release}) distribution-systemd-presets
%description release
Identifies the system as Duxova and sets the package manager defaults.

%package branding
Summary:        Logos, wallpaper, boot splash and boot menu theme of Duxova
Requires:       plymouth-plugin-two-step google-sans-flex-fonts firacode-nerd-fonts generic-logos
Provides:       plymouth(system-theme) = 1
%description branding
%{summary}.

%package desktop
Summary:        The Duxova desktop: Dux Shell with all Dux apps
Requires:       duxova-release duxova-branding duxova-tools
Requires:       pywalfox kf6-kimageformats qt6-qtimageformats
Requires:       dms greetd dux-icons dux-search dux-gop
# Dux Music only suggests these: sound outputs, and YouTube Music.
Requires:       pipewire-utils yt-dlp
# Dux Files: pictures of videos. fastfetch: images as a logo (shell.sh makes ours with ImageMagick), and the brightness of external monitors.
Requires:       ffmpegthumbnailer chafa-libs libddcutil ImageMagick
Requires:       (dux-qt-runtime or dux-qt-runtime-git)
Requires:       (dux-greeter or dux-greeter-git) (dux-files or dux-files-git)
Requires:       (dux-calendar or dux-calendar-git) (dux-edit or dux-edit-git)
Requires:       (dux-music or dux-music-git)
Requires:       bibata-cursor-themes kitty fastfetch btop fzf zoxide eza fd-find tldr git-core bash-completion matugen cava python3-libdnf5 wtype wl-clipboard libnotify
Requires:       xdg-desktop-portal-gtk xdg-user-dirs oo7-daemon oo7-portal pam_oo7 adw-gtk3-theme
Requires:       qt6-qtmultimedia i2c-tools fprintd-pam keyutils cups-pk-helper acl accountsservice
# The Software Depot reads Flatpak through its typelib.
Requires:       flatpak flatpak-libs python3-gobject-base
Requires:       mpv-material-osc qalculate
# Apps from outside the repositories (AppImages) that show their window with the WebKitGTK of the system. 127 MB.
Requires:       webkitgtk6.0
# Older AppImages do not start without FUSE 2: the library, and fusermount of fuse.
Requires:       fuse-libs fuse
# VPN of work or school, iPhones, Thunderbolt docks, and the sensors for rotation and light.
Requires:       NetworkManager-openvpn NetworkManager-openconnect gvfs-afc bolt iio-sensor-proxy
# Dux Settings has a page for it once its service runs. Off by default: it contacts Tailscale before anyone logs in.
Requires:       tailscale
%description desktop
%{summary}. Includes the Software Depot, Emoji Picker and Calculator plugins.

%package tools
Summary:        The duxova command and the package repositories of Duxova
Requires:       python3 dnf5 rpm sudo cabextract cryptsetup
%description tools
Switch window managers and release channels, install drivers.

%package snapshots
Summary:        Automatic btrfs snapshots that boot from the GRUB menu
Requires:       snapper btrfs-assistant btrfs-progs compsize libdnf5-plugin-actions grub2-tools dracut python3 libnotify
%description snapshots
%{summary}.

%package installer
Summary:        The graphical installer of Duxova
Requires:       calamares rsync efibootmgr grub2-tools-extra shim-x64 grub2-efi-x64 cryptsetup dosfstools e2fsprogs
# For the answer file: it changes the settings of Calamares.
Requires:       python3-pyyaml
# For answers that are encrypted.
Requires:       python3-cryptography e2fsprogs
%description installer
%{summary}. Only on the live image.

%package live
Summary:        The Duxova live session
Requires:       duxova-installer duxova-wm-niri
# dracut puts checkisomd5 in the initramfs, for the check in the boot menu.
Requires:       isomd5sum
# For the scale of sharp screens.
Requires:       wlr-randr
%description live
%{summary}. Only on the live image.

%package wm-niri
Summary:        Niri for Duxova
Requires:       duxova-desktop niri xwayland-satellite xdg-desktop-portal-gnome
%description wm-niri
%{summary}.
%package wm-hyprland
Summary:        Hyprland for Duxova
Requires:       duxova-desktop (hyprland or hyprland-git) hyprland-guiutils xdg-desktop-portal-hyprland
%description wm-hyprland
%{summary}.
%package wm-mango
Summary:        MangoWC for Duxova
Requires:       duxova-desktop mango xdg-desktop-portal-wlr
%description wm-mango
%{summary}.
%package wm-sway
Summary:        Sway for Duxova
Requires:       duxova-desktop sway sway-config-upstream xdg-desktop-portal-wlr
%description wm-sway
%{summary}.
%package wm-labwc
Summary:        labwc for Duxova
Requires:       duxova-desktop labwc xdg-desktop-portal-wlr
%description wm-labwc
%{summary}.
%package wm-scroll
Summary:        Scroll for Duxova
Requires:       duxova-desktop scroll xdg-desktop-portal-wlr
%description wm-scroll
%{summary}.
%package wm-miracle
Summary:        Miracle WM for Duxova
Requires:       duxova-desktop miracle-wm xdg-desktop-portal-wlr
%description wm-miracle
%{summary}.

%package wm-umbriel
Summary:        Umbriel for Duxova
# The login screen cannot run on Umbriel yet; it uses labwc.
Requires:       duxova-desktop umbriel xdg-desktop-portal-umbriel labwc
%description wm-umbriel
%{summary}.

%prep
%autosetup -c -a 1

%build
sed -i 's/@RELEASE@/%{fedora_release}/g' release/os-release installer/branding/branding.desc
./branding/render.sh rendered
python3 installer/translate.py translated
for ts in translated/lang/*.ts; do lrelease-qt6 -silent "$ts"; done

%install
share=%{buildroot}%{_datadir}/duxova
libexec=%{buildroot}%{_libexecdir}/duxova
install -d $share $libexec

# --- release: Fedora's common files with our identity
install -Dm644 release/os-release %{buildroot}%{_prefix}/lib/os-release
install -d %{buildroot}%{_sysconfdir}/dnf
ln -s ../usr/lib/os-release %{buildroot}%{_sysconfdir}/os-release
echo "Duxova release %{fedora_release}" > %{buildroot}%{_prefix}/lib/fedora-release
echo "cpe:/o:duxova:duxova:%{fedora_release}" > %{buildroot}%{_prefix}/lib/system-release-cpe
printf 'Duxova %{fedora_release}\nKernel \\r on \\m (\\l)\n\n' > %{buildroot}%{_prefix}/lib/issue
cp %{buildroot}%{_prefix}/lib/issue %{buildroot}%{_prefix}/lib/issue.net
for l in fedora-release redhat-release system-release; do ln -s ../usr/lib/fedora-release %{buildroot}%{_sysconfdir}/$l; done
for l in issue issue.net system-release-cpe; do ln -s ../usr/lib/$l %{buildroot}%{_sysconfdir}/$l; done
install -Dpm644 %{_prefix}/lib/rpm/macros.d/macros.dist %{buildroot}%{_prefix}/lib/rpm/macros.d/macros.dist
install -Dpm644 release/copr.vendor.conf %{buildroot}%{_datadir}/dnf/plugins/copr.vendor.conf
install -Dpm644 release/20-defaults.conf %{buildroot}%{_datadir}/dnf5/libdnf.conf.d/20-defaults.conf
install -Dpm644 release/allow-cmdline.conf %{buildroot}%{_datadir}/dnf5/vendors.d/allow-cmdline.conf
install -Dpm644 release/50-duxova-dux-music.conf %{buildroot}%{_datadir}/dnf5/vendors.d/50-duxova-dux-music.conf
install -Dm644 release/30-duxova.conf %{buildroot}%{_datadir}/dnf5/libdnf.conf.d/30-duxova.conf

# --- branding
theme=%{buildroot}%{_datadir}/plymouth/themes/duxova
install -d $theme && install -m644 rendered/plymouth/* branding/plymouth/duxova.plymouth $theme/
install -d $share/grub-theme && install -m644 rendered/grub/*.* branding/grub/theme.txt $share/grub-theme/
install -Dm644 rendered/backgrounds/duxova.jpg %{buildroot}%{_datadir}/backgrounds/duxova/duxova.jpg
install -Dm644 branding/logo/duxova-logo.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/duxova-logo.svg
install -Dm644 branding/logo/duxova-logo-symbolic.svg %{buildroot}%{_datadir}/icons/hicolor/symbolic/apps/duxova-logo-symbolic.svg
install -d $share/logo && install -m644 branding/logo/*.svg $share/logo/
install -Dm644 rendered/icons/duxova-logo-256.png %{buildroot}%{_datadir}/pixmaps/duxova-logo.png
install -m644 branding/plymouthd.conf $share/plymouthd.conf
install -Dm644 branding/dracut.conf %{buildroot}%{_prefix}/lib/dracut/dracut.conf.d/50-duxova.conf
python3 branding/boot-prompt.py $share/boot-prompt
module=%{buildroot}%{_prefix}/lib/dracut/modules.d/46duxova-prompt
install -Dm755 branding/dracut/module-setup.sh -t $module
install -m755 branding/dracut/duxova-ask-password $module/
install -m644 branding/dracut/{language,letters}.conf $module/

# --- desktop
python3 branding/wallpapers.py > desktop/skel/.local/state/dms/session.json
cp -r desktop/skel $share/skel
install -m644 rendered/logo.txt $share/logo.txt
install -Dm644 desktop/shell.sh %{buildroot}%{_sysconfdir}/profile.d/zz-duxova.sh
install -Dm755 desktop/vm-cursor %{buildroot}%{_prefix}/lib/systemd/user-environment-generators/60-duxova-vm-cursor
install -Dm644 desktop/vm-cursor.sh %{buildroot}%{_sysconfdir}/profile.d/duxova-vm-cursor.sh
install -Dm644 desktop/fastfetch.jsonc %{buildroot}%{_sysconfdir}/xdg/fastfetch/config.jsonc
install -d %{buildroot}%{_sysconfdir}/skel && cp -r desktop/skel/. %{buildroot}%{_sysconfdir}/skel/
install -m755 desktop/session-start $libexec/session-start
install -d %{buildroot}%{_userunitdir} && install -m644 desktop/units/* %{buildroot}%{_userunitdir}/
for unit in niri.service hyprland-session.target mango-session.target miracle-wm-session.target umbriel.service duxova-session.target; do
  install -d %{buildroot}%{_userunitdir}/$unit.wants
  ln -s ../dms.service %{buildroot}%{_userunitdir}/$unit.wants/dms.service
done
install -m644 desktop/greetd.toml desktop/kernel-args desktop/default-grub $share/
install -Dm644 desktop/labwc.desktop %{buildroot}%{_datadir}/wayland-sessions/labwc.desktop
install -Dm644 desktop/56-duxova.conf %{buildroot}%{_sysconfdir}/fonts/conf.d/56-duxova.conf
install -Dm644 desktop/90-duxova.conf %{buildroot}%{_prefix}/lib/environment.d/90-duxova.conf
install -Dm644 desktop/90_duxova.gschema.override %{buildroot}%{_datadir}/glib-2.0/schemas/90_duxova.gschema.override
install -Dm644 desktop/mimeapps.list %{buildroot}%{_sysconfdir}/xdg/mimeapps.list
install -Dm644 desktop/80-duxova.preset %{buildroot}%{_presetdir}/80-duxova.preset
install -Dm644 desktop/80-duxova-user.preset %{buildroot}%{_userpresetdir}/80-duxova.preset
install -d %{buildroot}%{_sysconfdir}/xdg/xdg-desktop-portal && install -m644 desktop/portals/* %{buildroot}%{_sysconfdir}/xdg/xdg-desktop-portal/
install -Dm644 desktop/firefox-policies.json %{buildroot}%{_sysconfdir}/firefox/policies/policies.json
install -Dm644 desktop/firefox-bookmarks.ini -t "$share"
install -Dm644 desktop/60-duxova-ddc.rules -t %{buildroot}%{_prefix}/lib/udev/rules.d
install -Dm644 desktop/duxova-greeter.conf -t %{buildroot}%{_prefix}/lib/tmpfiles.d
install -Dm644 desktop/greeter-settings.json -t "$share"
install -Dm644 desktop/icons/*.svg -t %{buildroot}%{_prefix}/local/share/icons/hicolor/scalable/apps
install -Dm644 desktop/flathub.flatpakrepo %{buildroot}%{_sysconfdir}/flatpak/remotes.d/flathub.flatpakrepo
install -d %{buildroot}%{_sysconfdir}/xdg/quickshell/dms-plugins
cp -r plugins/* %{buildroot}%{_sysconfdir}/xdg/quickshell/dms-plugins/
install -d %{buildroot}%{_sysconfdir}/xdg/quickshell/dms-plugins/duxova
install -m644 shell/plugin/* translated/Words.js %{buildroot}%{_sysconfdir}/xdg/quickshell/dms-plugins/duxova/
install -d %{buildroot}%{_datadir}/applications && install -m644 translated/zz-duxova-welcome.desktop %{buildroot}%{_datadir}/applications/
# The Software Depot in the launcher, as its own "Add" button does it. It looks in the home directory
# only; a link there stays current with this package and can still be removed in its settings.
depot=%{_sysconfdir}/xdg/quickshell/dms-plugins/dankSoftwareDepot entry=io.github.vinceecniv.DuxSoftwareDepot.desktop
sed "s|@OPEN@|$depot/scripts/open.sh|" "plugins/dankSoftwareDepot/$entry" > "$share/$entry"
install -Dm644 plugins/dankSoftwareDepot/assets/icons/dux-software-depot-dark.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/dux-software-depot.svg
install -Dm644 plugins/dankSoftwareDepot/assets/icons/dux-software-depot-symbolic.svg %{buildroot}%{_datadir}/icons/hicolor/symbolic/apps/dux-software-depot-symbolic.svg
for skel in %{buildroot}%{_sysconfdir}/skel $share/skel; do
  install -d "$skel/.local/share/applications"; ln -s "%{_datadir}/duxova/$entry" "$skel/.local/share/applications/$entry"
done
install -d $share/matugen && install -m644 desktop/matugen/* $share/matugen/
install -d $share/qss && install -m644 desktop/qss/* $share/qss/
install -m755 desktop/btrfs-assistant $libexec/btrfs-assistant
install -m755 desktop/keyring-unlock $libexec/keyring-unlock
install -Dm644 desktop/duxova-keyring@.service -t %{buildroot}%{_unitdir}
install -m755 desktop/open-firewall $libexec/open-firewall
install -m644 desktop/system-units/* -t %{buildroot}%{_unitdir}
# Not through the preset, which only counts for a new installation.
install -d %{buildroot}%{_unitdir}/multi-user.target.wants
for unit in path service; do ln -s ../duxova-firewall.$unit %{buildroot}%{_unitdir}/multi-user.target.wants/; done
install -d %{buildroot}%{_unitdir}/user@.service.d
printf '[Unit]\nWants=duxova-keyring@%%%%i.service\n' > %{buildroot}%{_unitdir}/user@.service.d/duxova-keyring.conf
# /usr/local goes before the entry of the package itself.
install -Dm644 desktop/btop.desktop %{buildroot}%{_prefix}/local/share/applications/btop.desktop
install -Dm644 desktop/btrfs-assistant.desktop %{buildroot}%{_prefix}/local/share/applications/btrfs-assistant.desktop
install -Dm644 branding/logo/duxova-snapshots.svg %{buildroot}%{_datadir}/icons/hicolor/scalable/apps/duxova-snapshots.svg
install -d $share/matugen/icons
for icon in desktop/icons/*.svg desktop/skel/.local/share/icons/hicolor/scalable/apps/*.svg branding/logo/duxova-{logo,snapshots}.svg; do sed -f desktop/icon-colors.sed "$icon" > "$share/matugen/icons/${icon##*/}"; done
# The logo has no background of its own, so it follows light and dark.
sed -i 's/colors.primary.dark.hex/colors.primary.default.hex/' $share/matugen/icons/duxova-logo.svg
sed -f desktop/icon-colors.sed plugins/dankSoftwareDepot/assets/icons/dux-software-depot-dark.svg > $share/matugen/icons/dux-software-depot.svg
install -Dm644 desktop/org.duxova.policy %{buildroot}%{_datadir}/polkit-1/actions/org.duxova.policy
install -Dm644 desktop/greeter-niri.kdl %{buildroot}%{_datadir}/greetd/niri_overrides.kdl

# --- tools
install -Dm755 tools/duxova %{buildroot}%{_bindir}/duxova
install -d %{buildroot}%{_unitdir} && install -m644 tools/duxova-extras.* %{buildroot}%{_unitdir}/
install -d $share/extras-notify && install -m644 translated/extras-notify/* $share/extras-notify/
install -d %{buildroot}%{_sysconfdir}/yum.repos.d && install -m644 tools/repos/*.repo %{buildroot}%{_sysconfdir}/yum.repos.d/

# --- snapshots
install -Dm755 snapshots/duxova-snapshot %{buildroot}%{_bindir}/duxova-snapshot
install -m755 snapshots/duxova-snapshot-notify $libexec/snapshot-notify
install -Dm644 snapshots/duxova-snapshot-notify.desktop %{buildroot}%{_sysconfdir}/xdg/autostart/duxova-snapshot-notify.desktop
install -Dm644 snapshots/duxova.actions %{buildroot}%{_sysconfdir}/dnf/libdnf5-plugins/actions.d/duxova.actions
install -m644 snapshots/snapper-root $share/snapper-root
install -d $share/snapshot-notify && install -m644 translated/snapshot-notify/* $share/snapshot-notify/
install -Dm755 snapshots/snapshot-space %{buildroot}%{_libexecdir}/duxova/snapshot-space
install -Dm755 snapshots/42_duxova_snapshots %{buildroot}%{_sysconfdir}/grub.d/42_duxova_snapshots
install -m755 snapshots/13_duxova_menu %{buildroot}%{_sysconfdir}/grub.d/13_duxova_menu
install -Dm755 snapshots/99-duxova-snapshots.install %{buildroot}%{_prefix}/lib/kernel/install.d/99-duxova-snapshots.install
install -d %{buildroot}%{_unitdir} && install -m644 snapshots/*.service snapshots/*.path %{buildroot}%{_unitdir}/

# --- the Duxova card on the About page of Dux Shell
install -Dm644 translated/DuxovaAbout.qml $share/shell/DuxovaAbout.qml
install -m644 shell/plugin/Wordmark.qml $share/shell/Wordmark.qml
install -m755 shell/duxova-shell-dir $libexec/duxova-shell-dir
install -m755 desktop/user-update $libexec/user-update
install -m755 desktop/gtk3-theme-due $libexec/gtk3-theme-due
install -m644 shell/notices.json $share/notices.json
install -Dm644 desktop/oo7-daemon.conf %{buildroot}%{_userunitdir}/oo7-daemon.service.d/50-duxova.conf
install -Dm644 desktop/boot-success.conf %{buildroot}%{_userunitdir}/grub-boot-success.timer.d/50-duxova.conf
install -Dm644 shell/dms-duxova.conf %{buildroot}%{_userunitdir}/dms.service.d/50-duxova.conf

# --- installer and live session
install -d %{buildroot}%{_sysconfdir}/calamares/modules %{buildroot}%{_datadir}/calamares/branding/duxova
install -m644 installer/settings.conf %{buildroot}%{_sysconfdir}/calamares/settings.conf
install -m644 installer/modules/*.conf %{buildroot}%{_sysconfdir}/calamares/modules/
install -m644 translated/modules/*.conf %{buildroot}%{_sysconfdir}/calamares/modules/
install -m644 installer/branding/* translated/strings.js rendered/installer/*.png %{buildroot}%{_datadir}/calamares/branding/duxova/
install -d %{buildroot}%{_datadir}/calamares/branding/duxova/lang && install -m644 translated/lang/*.qm %{buildroot}%{_datadir}/calamares/branding/duxova/lang/
ln -s %{_datadir}/fonts/material-symbols/MaterialSymbolsRounded.ttf %{buildroot}%{_datadir}/calamares/branding/duxova/symbols.ttf
install -m755 installer/finish-install installer/answers live/live-setup live/live-session live/has-3d live/start-installer live/scale-screens $libexec/
install -Dm644 live/duxova-live.service %{buildroot}%{_unitdir}/duxova-live.service
install -m644 live/greetd-live.toml $share/greetd-live.toml
install -Dm440 live/sudoers %{buildroot}%{_sysconfdir}/sudoers.d/duxova-live
# Calamares owns its launcher and icon in /usr/share; on the live image ours go before them.
install -Dm644 translated/calamares.desktop %{buildroot}/usr/local/share/applications/calamares.desktop
install -Dm644 rendered/installer/calamares.svg %{buildroot}/usr/local/share/icons/hicolor/scalable/apps/calamares.svg

%check
desktop-file-validate %{buildroot}/usr/local/share/applications/calamares.desktop
python3 snapshots/test_snapshot.py
python3 snapshots/test_notify.py
python3 installer/test_answers.py
python3 live/test_scale_screens.py
python3 tools/test_duxova.py
python3 desktop/test_user_update.py
python3 desktop/test_gtk3_theme.py
python3 desktop/test_open_firewall.py
python3 desktop/test_keyring_unlock.py
python3 branding/test_ask_password.py

%post tools
%systemd_post duxova-extras.timer
%preun tools
%systemd_preun duxova-extras.timer
%post snapshots
%systemd_post duxova-snapshot-sync.path duxova-boot-sync.service
%preun snapshots
%systemd_preun duxova-snapshot-sync.path duxova-boot-sync.service

%posttrans branding
# Refresh the theme on /boot when it is in use there.
if [ -d /boot/grub2/themes/duxova ]; then cp -r %{_datadir}/duxova/grub-theme/. /boot/grub2/themes/duxova/ || :; fi

# Firefox reads the bookmarks for a new profile only from its own file, which every update replaces.
# (%%{_libdir} is /usr/lib in a noarch package.)
%transfiletriggerin desktop -- %{_prefix}/lib64/firefox/distribution
ini=%{_prefix}/lib64/firefox/distribution/distribution.ini
if [ -f "$ini" ]; then
  sed -i '/^# Duxova/,$d' "$ini" && cat %{_datadir}/duxova/firefox-bookmarks.ini >> "$ini" || :
fi

# Fedora's start script links the language pack in the home folder, where Firefox 162 ignores it. From here Firefox
# installs the one of the system's language itself.
%transfiletriggerin desktop -- %{_prefix}/lib64/firefox/langpacks
cd %{_prefix}/lib64/firefox || exit 0
for pack in langpacks/langpack-*@firefox.mozilla.org.xpi; do
  [ -f "$pack" ] || continue
  language=${pack#*langpack-}; language=${language%%%%@*}
  install -d -m 755 distribution distribution/extensions "distribution/extensions/locale-$language" &&
    ln -sf "../../../$pack" "distribution/extensions/locale-$language/" || :
done

%files release
%{_prefix}/lib/os-release
%{_prefix}/lib/fedora-release
%{_prefix}/lib/system-release-cpe
%{_prefix}/lib/issue
%{_prefix}/lib/issue.net
%{_sysconfdir}/os-release
%{_sysconfdir}/fedora-release
%{_sysconfdir}/redhat-release
%{_sysconfdir}/system-release
%{_sysconfdir}/system-release-cpe
%config(noreplace) %{_sysconfdir}/issue
%config(noreplace) %{_sysconfdir}/issue.net
%{_prefix}/lib/rpm/macros.d/macros.dist
%{_datadir}/dnf/plugins/copr.vendor.conf
%{_datadir}/dnf5/libdnf.conf.d/*.conf
%{_datadir}/dnf5/vendors.d/allow-cmdline.conf
%{_datadir}/dnf5/vendors.d/50-duxova-dux-music.conf

%files branding
%license branding/LICENSE.dux-shell
%dir %{_datadir}/duxova
%{_datadir}/duxova/grub-theme
%{_datadir}/plymouth/themes/duxova
%{_datadir}/backgrounds/duxova
%{_datadir}/icons/hicolor/scalable/apps/duxova-logo.svg
%{_datadir}/icons/hicolor/symbolic/apps/duxova-logo-symbolic.svg
%{_datadir}/duxova/logo
%{_datadir}/pixmaps/duxova-logo.png
%{_datadir}/duxova/plymouthd.conf
%{_prefix}/lib/dracut/dracut.conf.d/50-duxova.conf
%{_prefix}/lib/dracut/modules.d/46duxova-prompt
%{_datadir}/duxova/boot-prompt

%files desktop
%dir %{_libexecdir}/duxova
%{_libexecdir}/duxova/session-start
%{_datadir}/duxova/greeter-settings.json
%{_libexecdir}/duxova/duxova-shell-dir
%{_libexecdir}/duxova/user-update
%{_libexecdir}/duxova/gtk3-theme-due
%{_datadir}/duxova/notices.json
%{_datadir}/duxova/shell
%{_datadir}/duxova/skel
%config(noreplace) %{_sysconfdir}/fonts/conf.d/56-duxova.conf
%{_datadir}/duxova/greetd.toml
%{_datadir}/duxova/kernel-args
%{_datadir}/duxova/default-grub
%{_datadir}/duxova/firefox-bookmarks.ini
%{_prefix}/lib/udev/rules.d/60-duxova-ddc.rules
%{_prefix}/lib/tmpfiles.d/duxova-greeter.conf
%{_prefix}/local/share/icons/hicolor/scalable/apps/{org.gnome.*,kitty,mpv,firefox}.svg
%{_sysconfdir}/skel/.config
%{_sysconfdir}/skel/.local
%{_userunitdir}/*
%{_prefix}/lib/environment.d/90-duxova.conf
%{_datadir}/glib-2.0/schemas/90_duxova.gschema.override
%config(noreplace) %{_sysconfdir}/xdg/mimeapps.list
%config(noreplace) %{_sysconfdir}/xdg/fastfetch
%config(noreplace) %{_sysconfdir}/profile.d/zz-duxova.sh
%{_sysconfdir}/profile.d/duxova-vm-cursor.sh
%{_prefix}/lib/systemd/user-environment-generators/60-duxova-vm-cursor
%{_prefix}/local/share/applications/btop.desktop
%{_datadir}/duxova/logo.txt
%{_presetdir}/80-duxova.preset
%{_userpresetdir}/80-duxova.preset
%config(noreplace) %{_sysconfdir}/xdg/xdg-desktop-portal/*.conf
%config(noreplace) %{_sysconfdir}/firefox/policies/policies.json
%config(noreplace) %{_sysconfdir}/flatpak/remotes.d/flathub.flatpakrepo
%{_sysconfdir}/xdg/quickshell/dms-plugins
%{_datadir}/duxova/io.github.vinceecniv.DuxSoftwareDepot.desktop
%{_datadir}/icons/hicolor/scalable/apps/dux-software-depot.svg
%{_datadir}/icons/hicolor/symbolic/apps/dux-software-depot-symbolic.svg
%{_datadir}/greetd
%{_datadir}/duxova/matugen
%{_datadir}/duxova/qss
%{_libexecdir}/duxova/btrfs-assistant
%{_libexecdir}/duxova/keyring-unlock
%{_unitdir}/duxova-keyring@.service
%{_libexecdir}/duxova/open-firewall
%{_unitdir}/duxova-firewall.*
%{_unitdir}/multi-user.target.wants/duxova-firewall.*
%{_unitdir}/user@.service.d/duxova-keyring.conf
%{_prefix}/local/share/applications/btrfs-assistant.desktop
%{_datadir}/icons/hicolor/scalable/apps/duxova-snapshots.svg
%{_datadir}/applications/zz-duxova-welcome.desktop
%{_datadir}/polkit-1/actions/org.duxova.policy

%files tools
%{_bindir}/duxova
%{_unitdir}/duxova-extras.*
%dir %{_datadir}/duxova
%{_datadir}/duxova/extras-notify
%config(noreplace) %{_sysconfdir}/yum.repos.d/*.repo

%files snapshots
%{_bindir}/duxova-snapshot
%{_libexecdir}/duxova/snapshot-notify
%{_datadir}/duxova/snapper-root
%{_datadir}/duxova/snapshot-notify
%{_libexecdir}/duxova/snapshot-space
%{_sysconfdir}/xdg/autostart/duxova-snapshot-notify.desktop
%config(noreplace) %{_sysconfdir}/dnf/libdnf5-plugins/actions.d/duxova.actions
%{_sysconfdir}/grub.d/13_duxova_menu
%{_sysconfdir}/grub.d/42_duxova_snapshots
%{_prefix}/lib/kernel/install.d/99-duxova-snapshots.install
%{_unitdir}/duxova-snapshot-sync.*
%{_unitdir}/duxova-boot-sync.service

%files installer
%{_sysconfdir}/calamares
%{_datadir}/calamares/branding/duxova
%{_libexecdir}/duxova/finish-install
%{_libexecdir}/duxova/answers

%files live
%{_libexecdir}/duxova/live-setup
%{_libexecdir}/duxova/live-session
%{_libexecdir}/duxova/has-3d
%{_libexecdir}/duxova/start-installer
%{_libexecdir}/duxova/scale-screens
%{_unitdir}/duxova-live.service
%{_datadir}/duxova/greetd-live.toml
%{_sysconfdir}/sudoers.d/duxova-live
/usr/local/share/applications/calamares.desktop
/usr/local/share/icons/hicolor/scalable/apps/calamares.svg

%files wm-niri
%files wm-hyprland
%files wm-mango
%files wm-sway
%files wm-labwc
%{_datadir}/wayland-sessions/labwc.desktop
%files wm-scroll
%files wm-miracle
%files wm-umbriel
