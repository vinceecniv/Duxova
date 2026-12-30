%global gf_commit fa826bb2a3e26df8c1bee99351fc0d039aeed7d2
%global nerd 3.5.1
Name:           dux-fonts
Version:        1
Release:        1%{?dist}
Summary:        The typefaces of Dux Shell, for the whole system
License:        OFL-1.1
Vendor:         Duxova
URL:            https://github.com/google/fonts/tree/main/ofl/googlesansflex
Source0:        https://raw.githubusercontent.com/google/fonts/%{gf_commit}/ofl/googlesansflex/GoogleSansFlex%5BROND,opsz,slnt,wdth,wght%5D.ttf#/GoogleSansFlex.ttf
Source1:        https://raw.githubusercontent.com/google/fonts/%{gf_commit}/ofl/googlesansflex/OFL.txt
Source2:        https://github.com/ryanoasis/nerd-fonts/releases/download/v%{nerd}/FiraCode.tar.xz
BuildArch:      noarch
BuildRequires:  fontconfig

%description
Dux Shell has these fonts built in, where other programs cannot use them.

%package -n google-sans-flex-fonts
Summary:        Google Sans Flex, the variable font of Material 3 Expressive
Requires:       fontpackages-filesystem
%description -n google-sans-flex-fonts
Variable sans serif with axes for weight, width, optical size, slant and roundness.

%package -n firacode-nerd-fonts
Summary:        Fira Code with the Nerd Fonts symbols
Requires:       fontpackages-filesystem
%description -n firacode-nerd-fonts
Monospace font with ligatures and the symbols that many terminal programs use.

%prep
cd %{_sourcedir} && sha256sum --check <<'S'
a9ac770798857d5e8ac593ced42b22e40a7c08cec98319f92b0eccc2783a77ba  GoogleSansFlex.ttf
fc13d69f63e36d284b6e383d4d1463d8ad404f0aa065e57cf961252d51063137  OFL.txt
68e3bd6164864b8b514605bc34e3a87ac401c8c48682fcce6478c70263340207  FiraCode.tar.xz
S
%setup -q -c -T -a 2

%install
install -Dpm644 %{SOURCE0} %{buildroot}%{_datadir}/fonts/google-sans-flex/GoogleSansFlex.ttf
install -Dpm644 %{SOURCE1} %{buildroot}%{_datadir}/licenses/google-sans-flex-fonts/OFL.txt
for w in Regular Medium SemiBold Bold; do
  install -Dpm644 FiraCodeNerdFontMono-$w.ttf -t %{buildroot}%{_datadir}/fonts/firacode-nerd/
  install -Dpm644 FiraCodeNerdFont-$w.ttf -t %{buildroot}%{_datadir}/fonts/firacode-nerd/
done
install -Dpm644 LICENSE %{buildroot}%{_datadir}/licenses/firacode-nerd-fonts/LICENSE

%check
fc-scan -f '%%{family}\n' %{buildroot}%{_datadir}/fonts/google-sans-flex/*.ttf | grep -q 'Google Sans Flex'
fc-scan -f '%%{family}\n' %{buildroot}%{_datadir}/fonts/firacode-nerd/*.ttf | grep -q 'FiraCode Nerd Font Mono'

%files -n google-sans-flex-fonts
%license %{_datadir}/licenses/google-sans-flex-fonts
%{_datadir}/fonts/google-sans-flex
%files -n firacode-nerd-fonts
%license %{_datadir}/licenses/firacode-nerd-fonts
%{_datadir}/fonts/firacode-nerd
