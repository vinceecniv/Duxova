# Duxova

Fedora 45 with Dux Shell. Start with README.md; docs/design.md has every decision and its reason, docs/testing.md the tests, docs/release-upgrade.md Fedora 46 and Copr.

## Working here
- Talk Dutch with the owner. Code, comments, commits and docs are in English.
- Commit as vinceecniv with the GitHub noreply address, and push. No private data in this repository.
- Every text a user sees comes in 16 languages: en nl de fr es it pt (Brazilian) pl ru uk sv hu vi ja ko zh.
- Ask before erasing the owner's VM (`vm`, disk `out/vm/disk.qcow2`). Use `soft` for tests.

## Build
- `build/build-rpms.sh duxova` takes 10-20 s, `calamares` 7-8 minutes. `build-iso.sh root` 3.5 minutes, `iso` 1 minute with TEST=1.
- On a new machine run `build/build-rpms.sh` without names first: it makes the whole of `out/repo`.
- Do not build packages during `build-iso.sh root`: it installs from `out/repo`.
- Do not name `dux-fonts` and `duxova` in one call: duxova needs the fonts from the index.
- All our packages have `Vendor: Duxova`. dnf does not replace a package by one of another vendor, so we only build what no enabled repository has; `build-iso.sh root` checks it. See Vendors in docs/design.md.
- `scripts/import-dms-configs.sh` overwrites the default configs with those of upstream. Changes to them belong in that script too.
- Dux Icons only recolours `dev.duxlabs.*`. Ours are matugen templates in `desktop/skel/.config/matugen/config.toml`.
- `CompositorService.qml` and `SettingsSpec.js` of Dux Shell show what its settings pages check.

## State on 2 January 2027
Works in a VM: encrypted install, snapshots and rollback (also from the boot menu after an interrupted start, and from the window), all of the welcome window, the disk with a passphrase, a PIN code, the chip alone or no passphrase, one password at startup, the login screen, Niri and Umbriel sessions, an answer file (docs/answers.md) from an ISO and a stick (also encrypted, with the code and the passwords of Duxova Liftoff), with the wallpaper, the photo and the screens of the old system. Extras from the answers (Steam, Pika Backup, Tailscale, typing Japanese) come after the first start. The settings of Dux Shell of another computer come along, with its plugins after the first start. Printers without a driver come along too (invented ones in a VM, and a real HP on the owner's computer). A disk that looks like Windows is named before it is erased, and stays untouched when Duxova goes on another one. Duxova Liftoff also works on Windows 11 (in a VM with Secure Boot, a TPM and BitLocker), up to the installer with the choices filled in; the installer names the disk with a real Windows. The live session scales sharp screens and has a card with the way back to the installer and turning off. A new app can be offered to existing users (`offer` in `shell/notices.json`, steps in docs/design.md); nothing is offered yet.

Not tested yet:
- Installing next to or over a real Windows, and starting Windows afterwards from the other disk
- Liftoff for Windows on a real computer, with real Wi-Fi, and on Windows 10; the `.exe` is not signed
- The scale of the live session on real sharp screens, and with two screens
- Printers on USB, and those of an office
- Real hardware, NVIDIA, and Secure Boot with it (also `duxova nvidia --secure-boot`, for turning it on later)
- Hyprland, MangoWC, Sway, labwc, Scroll and Miracle WM in daily use (they start)
- The PIN code question at startup in another language than Dutch
- Dux Files stable on the git runtime; Chinese and Korean input
- The translations, by native speakers

Open:
- Copr: prepared, nothing published. The owner creates a Fedora account. Dux Labs was asked about the name on 31 December 2026; wait for the answer.
- Signing of the checksums before a public release.
- The duxonaut certificate and counting: `~/Code/duxova-website` (github.com/duxova/website, private), not online yet; the owner sets up Cloudflare. When it is, fill in `CERTIFICATE` and `COUNT_URL` in `packages/duxova/tools/duxova` and `countUrl` in Liftoff, and change Privacy in README.md.
- Offered, no answer yet: propose to Dux Labs that Digital Wellbeing can ignore apps.
