# Scroll carries its own wlroots, linked statically, like its other packages do.
Name:           scroll
Version:        1.12.22
Release:        1%{?dist}
Summary:        Wayland compositor based on Sway with a scrolling layout
License:        MIT
Vendor:         Duxova
URL:            https://github.com/dawsers/scroll
Source0:        %{url}/archive/refs/tags/%{version}.tar.gz
Provides:       bundled(wlroots) = 0.21

BuildRequires:  gcc gcc-c++ meson >= 1.3 scdoc glslang hwdata-devel readline-devel
BuildRequires:  pkgconfig(cairo) pkgconfig(gdk-pixbuf-2.0) pkgconfig(json-c) pkgconfig(libpcre2-8) pkgconfig(lua)
BuildRequires:  pkgconfig(pango) pkgconfig(pangocairo) pkgconfig(libsystemd) pkgconfig(libevdev) pkgconfig(libudev)
BuildRequires:  pkgconfig(wayland-client) pkgconfig(wayland-server) pkgconfig(wayland-cursor) pkgconfig(wayland-protocols)
BuildRequires:  pkgconfig(xkbcommon) pkgconfig(pixman-1) pkgconfig(libinput) pkgconfig(libdrm) pkgconfig(gbm) pkgconfig(egl)
BuildRequires:  pkgconfig(glesv2) pkgconfig(vulkan) pkgconfig(libseat) pkgconfig(libdisplay-info) pkgconfig(libliftoff) pkgconfig(lcms2)
BuildRequires:  pkgconfig(xcb) pkgconfig(xcb-icccm) pkgconfig(xcb-errors) pkgconfig(xcb-renderutil) pkgconfig(xcb-composite)
BuildRequires:  pkgconfig(xcb-ewmh) pkgconfig(xcb-render) pkgconfig(xcb-res) pkgconfig(xcb-xfixes) pkgconfig(xwayland)
Requires:       xorg-x11-server-Xwayland mesa-dri-drivers

%description
Scroll is a fork of Sway whose layout is a strip of columns, like PaperWM or Niri.

%prep
%autosetup

%build
%meson --auto-features=auto -Dwerror=false -Dsd-bus-provider=libsystemd -Dman-pages=enabled
%meson_build

%install
%meson_install --skip-subprojects
install -d %{buildroot}%{_datadir}/xdg-desktop-portal
printf '[preferred]\ndefault=gtk\norg.freedesktop.impl.portal.ScreenCast=wlr\norg.freedesktop.impl.portal.Screenshot=wlr\norg.freedesktop.impl.portal.Inhibit=none\n' \
  > %{buildroot}%{_datadir}/xdg-desktop-portal/scroll-portals.conf

%files
%license LICENSE
%{_bindir}/scroll*
%{_sysconfdir}/scroll
%{_datadir}/wayland-sessions/scroll.desktop
%{_datadir}/xdg-desktop-portal/scroll-portals.conf
%{_datadir}/bash-completion/completions/scroll*
%{_datadir}/zsh/site-functions/_scroll*
%{_datadir}/fish/vendor_completions.d/scroll*
%{_datadir}/backgrounds/scroll
%{_datadir}/icons/scroll.png
%{_mandir}/man*/scroll*
