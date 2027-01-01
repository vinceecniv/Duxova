<picture>
  <source media="(prefers-color-scheme: dark)" srcset="packages/duxova/branding/logo/duxova-wordmark-dark.svg">
  <img alt="Duxova" src="packages/duxova/branding/logo/duxova-wordmark-light.svg" height="72">
</picture>

A desktop distribution around [Dux Shell](https://github.com/duxlabs-dev/dux-shell) on a clean Fedora 45 base. Regular packages and dnf, not atomic. x86_64 with UEFI only.

**Duxova** = Dux + *nova*, Latin for "new". A new star built around Dux Shell.

> Status: development. No public release yet. Unofficial: not a Dux Labs or Fedora product. Made by one person with AI: see [What to expect](#what-to-expect) and [AI](#ai).

## What is in it

| Part | Choice |
|---|---|
| Base | The Fedora 45 Workstation package groups, without GNOME |
| Shell and apps | Dux Shell, Greeter, Files, Calendar, Edit, Icons, Search, GOP, Dux Music |
| Terminal | kitty with its cursor trail on, in the colours of Dux Shell |
| Plugins | Dux Software Depot (in the main bar), Emoji Picker (`Mod+.`) |
| Window managers | Niri (default), Hyprland, MangoWC, Sway, labwc, Scroll, Miracle WM, Umbriel |
| Boot | GRUB and Plymouth in the Duxova style, with a Material 3 loading shape, Secure Boot through Fedora's signed chain |
| Disk | btrfs subvolumes, separate `/boot`, optional LUKS2 with a graphical prompt |
| Snapshots | Snapper: around every dnf transaction and on a timeline. Bootable from GRUB (the menu hides after a good start; hold Shift or press Esc). Own page in the Duxova window, which also opens Btrfs Assistant |
| Defaults | RPM Fusion codecs and hardware decoding, Flathub, 10 parallel dnf downloads, zram, fstrim, fwupd, Bibata cursors |
| Welcome window | Key bindings, wallpaper, light/dark, night light, layout, and one-click extras: NVIDIA, Pika Backup, Microsoft fonts, the passphrase, a PIN code or automatic unlocking of the disk, snapshots, gaming, Tailscale, Chinese/Japanese/Korean input |
| Installer | Calamares in a live session with Dux Shell on labwc, which also starts without 3D. Takes [a whole disk](docs/design.md#one-system-per-disk); two systems on one disk are not supported |

## Build

Needs podman and about 40 GB of free space. No root, no Fedora host.

```sh
podman build -t duxova-builder build/
build/build-rpms.sh            # out/repo
build/build-iso.sh             # out/Duxova-45-<date>-x86_64.iso; the name without a date links to the newest
TEST=1 build/build-iso.sh       # larger, but ready sooner
CODECS=0 build/build-iso.sh    # without the RPM Fusion codecs
```

`build/build-iso.sh root` and `build/build-iso.sh iso` run the two halves apart. [docs/testing.md](docs/testing.md) shows how to test in a VM.

## Use

```sh
duxova                         # overview
duxova wm add sway             # another window manager; choose it at login
duxova wm default hyprland     # also runs the login screen on it
duxova channel                 # what each component follows
duxova channel shell git       # Dux Shell from git; "stable" goes back
duxova channel niri git        # stable (upstream release) or git
duxova snapshot                # list; also create and rollback
duxova nvidia                  # NVIDIA driver, with Secure Boot keys when needed
duxova tpm pin                 # unlock the encrypted disk with a short PIN code; `tpm auto`: with nothing to type
duxova passphrase              # change the passphrase of the encrypted disk; `passphrase remove`: no passphrase, no protection
duxova gaming                  # Steam, GameMode, MangoHud
duxova tailscale on            # Tailscale, which is installed but off; log in through Dux Settings
duxova input ja                # type Chinese (zh), Japanese (ja) or Korean (ko)
duxova ms-fonts                # the real Arial, Verdana, Georgia...; free stand-ins are there already
```

Niri and Miracle WM need 3D acceleration. In a VM, turn it on or choose another window manager. The other five also run without it; `tests/no-3d.sh` checks this.

## Privacy

Duxova itself collects nothing and has no server. Counting happens in two places, without an identifier:

- **Systems.** Once a week dnf adds a mark to one of its normal requests to Fedora, as on every Fedora system. It says "Duxova", the version, "desktop", the processor type and roughly how old the installation is. Fedora [publishes the totals](https://data-analysis.fedoraproject.org/csv-reports/countme/totals.csv); `scripts/users.py` shows ours. Turn it off with `sudo dnf config-manager setopt fedora.countme=0 updates.countme=0`.
- **Downloads of the ISO**, once there is one: only totals per week.

As with any download, the servers of Fedora, RPM Fusion, Flathub and Copr see your IP address.

## What to expect

Duxova is made by one person, in their spare time. Not a professional programmer, but a professional nerd.

- There are no promises about support, response times or the long term.
- You are not locked in. The source is open, and underneath it is a fairly standard Fedora with Dux Shell. Nearly all packages come straight from Fedora, RPM Fusion, Dux Labs and the makers of the window managers, and those updates do not depend on this project. Only our own small packages do, and with them the step to the next Fedora release.
- As with any system: keep backups of your files.

## Report a problem

Open Duxova in the launcher, then More > Report a problem. It collects the versions, the hardware and the error messages, leaves out personal data as well as it can, shows you the result and opens the form on GitHub. In a terminal: `duxova report`. You can write in your own language.

## AI

Duxova is built entirely with the help of AI: code, texts, translations and documentation. Issues and pull requests are also handled and answered with the help of AI. Here AI is welcome and the standard, for your contributions too.

If that is not for you, that is fine. Now you know, and you can make your own choice.

## Layout of this repository

| Path | |
|---|---|
| `packages/duxova` | One spec for all Duxova packages: release, branding, desktop, tools, snapshots, installer, live, `wm-*` |
| `packages/scroll` | Packages that no usable Fedora 45 repository has |
| `image/` | Package lists of the image |
| `build/` | Container and build scripts |
| `scripts/` | Imports from upstream: compositor configs, bar layout, plugins; `users.py` counts the systems |
| `copr/`, `build/srpms.sh` | Publishing the packages in Copr; not in use yet |
| `docs/` | [Design](docs/design.md), [testing](docs/testing.md) |
