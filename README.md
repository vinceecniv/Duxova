<picture>
  <source media="(prefers-color-scheme: dark)" srcset="packages/duxova/branding/logo/duxova-wordmark-dark.svg">
  <img alt="Duxova" src="packages/duxova/branding/logo/duxova-wordmark-light.svg" height="72">
</picture>

**A complete desktop around [Dux Shell](https://github.com/duxlabs-dev/dux-shell), on a clean Fedora 45 base.** One style from the boot menu to the last window, and a way back when something goes wrong.

<a href="docs/pictures/start-light.webp"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/start-dark.webp"><img alt="The desktop of Duxova with the Duxova window: handy keys, and pages for appearance, extras, snapshots, the disk and the system" src="docs/pictures/start-light.webp"></picture></a>

> **Status: development.** No public release yet. Unofficial: not a Dux Labs or Fedora product. Made by one person with AI: see [What to expect](#what-to-expect) and [AI](#ai).

**Duxova** = Dux + *nova*, Latin for "new". A new star built around Dux Shell. Regular packages and dnf, not atomic. For computers with a 64-bit Intel or AMD processor (x86_64) and UEFI.

## Why Duxova

Duxova is how I like to use Linux. You can gather all the parts yourself and complete your system piece by piece, and that has its own charm. Duxova is for starting with everything already there: taken care of down to the details, with a high-end feel.

The Dux desktop is beautiful, powerful and modern. Duxova wants to put it within everyone's reach, at its very best.

It gave me back the fun of using my computer. I am at the wheel again, with a system that is **mine** and that works for **me**, in every way.

**Why I make it.** First of all for the joy of making: creating something beautiful and complete, the way I think it should be. And who knows, others may like it too. The idea that something I made can help people use their computer with more ease and more fun is the icing on the cake.

**Why now?** In my opinion, Linux with Duxova can be a very capable replacement for Windows or an Intel Mac for many people in 2027. Linux is in good shape: more hardware and more apps than ever work well on it, and the momentum keeps growing. Duxova helps to round off the sharp edges that are left, with Liftoff for the move and snapshots as a way back. The result is a smooth experience that only gets better with every new release of the software underneath.

**Why Fedora?** After a lot of distro hopping it is the Linux base I like best: stable, with good choices and up-to-date software.

**Why not atomic?** For me it adds little, and next to its advantages it certainly has drawbacks too. Maybe it is the future, but not yet for me.

## One style from the first second

<img alt="Starting Duxova: the logo with a turning shape, the passphrase of the disk is typed, and the start goes on" src="docs/pictures/boot.webp">

The start has the style of the desktop, also where you unlock an encrypted disk. Prefer less typing? Use a short PIN code, or let the security chip of the computer unlock the disk.

| | |
|:-:|:-:|
| <img alt="The login screen with a large clock" src="docs/pictures/login.webp"> | <a href="docs/pictures/launcher-light.webp"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/launcher-dark.webp"><img alt="The launcher, which finds apps, files and settings" src="docs/pictures/launcher-light.webp"></picture></a> |
| **The login screen** has your wallpaper and colours | **The launcher**: press `Super` and type. Apps, files, settings |

## A way back

Duxova keeps a snapshot of the system before dnf installs, updates or removes something. Go back from the Duxova window, or from the boot menu when the system no longer starts. Your own files are not part of it: they stay as they are.

| | |
|:-:|:-:|
| <a href="docs/pictures/snapshots-light.webp"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/snapshots-dark.webp"><img alt="The page with snapshots, each with a button to restore it" src="docs/pictures/snapshots-light.webp"></picture></a> | <img alt="The boot menu in the style of Duxova, with a list of snapshots to start from" src="docs/pictures/boot-menu.webp"> |
| **In the Duxova window**, one button for each moment | **In the boot menu**, when nothing else works |

## Make it yours

| | |
|:-:|:-:|
| <a href="docs/pictures/look-light.webp"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/look-dark.webp"><img alt="The page Appearance, with ten wallpapers, a dark theme and night light" src="docs/pictures/look-light.webp"></picture></a> | <a href="docs/pictures/system-light.webp"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/system-dark.webp"><img alt="The page System, with stable or git for each part, and a list of window managers" src="docs/pictures/system-light.webp"></picture></a> |
| **Wallpaper, light or dark.** The colours of the apps follow | **Eight window managers**, and stable or git for each part |

<a href="docs/pictures/tiled-light.webp"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/pictures/tiled-dark.webp"><img alt="A terminal and the file manager side by side in Niri" src="docs/pictures/tiled-light.webp"></picture></a>

## Bring your computer along

[Duxova Liftoff](https://github.com/duxova/liftoff) runs on the computer you have now and makes a USB drive that already knows your language, Wi-Fi, wallpaper, screens and printers. In development too.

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
| Snapshots | Snapper: around every dnf transaction and on a timeline. Bootable from GRUB (the menu hides after a good start; hold Shift or press Esc once). Own page in the Duxova window, which also opens Btrfs Assistant |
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
- Coming from Windows or a Mac? Check first that the apps you cannot do without work on Linux. Adobe apps, Microsoft Office and some online games do not; often there is a good alternative or a version in the browser.
- Duxova has not been tested on a Mac yet. Intel Macs from about 2018 to 2020, with the T2 chip, need extra work that Duxova does not do.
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
