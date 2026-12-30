%global debug_package %{nil}
Name:           dux-music
Version:        0.1.1
Release:        1%{?dist}
Summary:        Music player for local files, Subsonic, Jellyfin and YouTube Music
License:        MIT
Vendor:         Duxova
URL:            https://github.com/Conava/dux-music
Source0:        %{url}/releases/download/v%{version}/dmusic-%{version}-x86_64.tar.gz
Source1:        %{url}/releases/download/v%{version}/SHA256SUMS
ExclusiveArch:  x86_64
Requires:       (dux-qt-runtime or dux-qt-runtime-git) pipewire-utils
Recommends:     mpv yt-dlp

%description
Dux Music in the look of Dux Shell. Packaged from the upstream release build.

%prep
cd %{_sourcedir} && sha256sum --check --ignore-missing SHA256SUMS
%setup -q -c

%install
cp -a usr %{buildroot}/

%files
%license %{_datadir}/licenses/dux-music
%{_bindir}/dmusic
%{_datadir}/applications/io.github.conava.DuxMusic.desktop
%{_datadir}/icons/hicolor/scalable/apps/dev.duxlabs.music.svg
%{_datadir}/metainfo/io.github.conava.DuxMusic.metainfo.xml
