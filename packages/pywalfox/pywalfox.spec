%global sha256 979129545ce9282bd49351a37d1c66b4ec211b27d14318b5c3113a2b69c6d40d
Name:           pywalfox
Version:        2.9.0
Release:        2%{?dist}
Summary:        Gives Firefox the colors of the desktop theme
License:        MPL-2.0
Vendor:         Duxova
URL:            https://github.com/Frewacom/pywalfox-native
Source0:        https://files.pythonhosted.org/packages/b0/60/de4698c489f2e23d4f8ae4bebdef77eb94f304152949b48cbdf9b4e6edb0/pywalfox-%{version}-py3-none-any.whl
BuildArch:      noarch
BuildRequires:  python3-devel unzip
Requires:       mozilla-filesystem

%description
The helper of the Firefox add-on Pywalfox. Dux Shell writes its colors to
~/.cache/wal/colors.json and calls this helper, which hands them to the add-on.

%prep
echo "%{sha256}  %{SOURCE0}" | sha256sum --check
%setup -q -c -T
unzip -q %{SOURCE0}

%install
install -d %{buildroot}%{python3_sitelib} && cp -r pywalfox pywalfox-%{version}.dist-info %{buildroot}%{python3_sitelib}/
rm -r %{buildroot}%{python3_sitelib}/pywalfox/bin %{buildroot}%{python3_sitelib}/pywalfox/channel/win
install -d %{buildroot}%{_bindir} %{buildroot}%{_libexecdir}
printf '#!/usr/bin/python3 -sP\nimport sys\nfrom pywalfox.__main__ import main\nsys.exit(main())\n' > %{buildroot}%{_bindir}/pywalfox
# Firefox starts this one; `pywalfox install` would make a copy in each home folder instead.
# The add-on calls the helper outdated when it has no version within 3 seconds, which a busy computer does
# not always make. So this answers before Python starts: four bytes with the length, then the message.
cat > %{buildroot}%{_libexecdir}/pywalfox-host <<'EOF'
#!/usr/bin/sh
message='{"action": "debug:version", "success": true, "data": "%{version}"}'
printf "\\$(printf %%o ${#message})\\0\\0\\0%%s" "$message"
exec /usr/bin/pywalfox start
EOF
chmod 755 %{buildroot}%{_bindir}/pywalfox %{buildroot}%{_libexecdir}/pywalfox-host
install -d %{buildroot}%{_prefix}/lib64/mozilla/native-messaging-hosts
sed 's|<path>|%{_libexecdir}/pywalfox-host|' pywalfox/assets/manifest.json > %{buildroot}%{_prefix}/lib64/mozilla/native-messaging-hosts/pywalfox.json

%files
%license pywalfox-%{version}.dist-info/licenses/LICENSE
%{_bindir}/pywalfox
%{_libexecdir}/pywalfox-host
%{python3_sitelib}/pywalfox
%{python3_sitelib}/pywalfox-%{version}.dist-info
%{_prefix}/lib64/mozilla/native-messaging-hosts/pywalfox.json
