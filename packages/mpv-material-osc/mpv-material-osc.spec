%global debug_package %{nil}
%global sha256 0bad653d36d14d79b7ba385197b1c828137ff8a2937af5bd152f579c7dd08336
Name:           mpv-material-osc
Version:        0.0.16
Release:        3%{?dist}
Summary:        Material 3 controls for the mpv video player
License:        GPL-3.0-only AND OFL-1.1 AND Apache-2.0
Vendor:         Duxova
URL:            https://github.com/brahmkshatriya/material-osc
Source0:        %{url}/releases/download/%{version}/material-osc.zip
BuildArch:      noarch
BuildRequires:  unzip
Requires:       mpv
# Its buttons ask for a file or a link with zenity; that shows the file window of the portal.
Requires:       zenity

%description
On-screen controls, menus and a welcome screen for mpv in Material 3 style. For all users;
players that start mpv with --no-config do not load it.

%prep
echo "%{sha256}  %{SOURCE0}" | sha256sum --check
%setup -q -c
# The release compares its version with itself and then calls itself "dev-build".
sed -i 's/if current_version=="%{version}"then current_version="dev-build"end//' scripts/material-osc.lua
! grep -q '"%{version}"then current_version="dev-build"' scripts/material-osc.lua

%install
conf=%{buildroot}%{_sysconfdir}/mpv
install -Dm644 scripts/material-osc.lua $conf/scripts/material-osc.lua
# Not among the system fonts: they are cut-down versions of fonts that go by the same name.
install -d $conf/fonts $conf/script-opts && install -m644 fonts/* $conf/fonts/
# dnf brings updates, not the script itself. SponsorBlock would tell a server which video is watched.
printf 'mode=never\nlast_check=0\n' > $conf/script-opts/material-osc-updater.conf
cat > $conf/script-opts/material-osc.conf <<'C'
accent_color="#D0BCFF"
show_on_mouse_move=yes
sponsorblock_should_use=no
C

%files
%license material-osc-LICENSE.md
%{_sysconfdir}/mpv/scripts/material-osc.lua
%{_sysconfdir}/mpv/fonts
%config(noreplace) %{_sysconfdir}/mpv/script-opts/material-osc*.conf
