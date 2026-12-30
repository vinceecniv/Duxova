# Design

## Disk

| Partition | File system | |
|---|---|---|
| `/boot/efi` | FAT32, 600 MiB | Fedora's signed shim and GRUB |
| `/boot` | ext4, 2 GiB | Kernels, GRUB menu. Never encrypted |
| `/` | btrfs, optionally in LUKS2 | The subvolumes below |

| Subvolume | Mounted at | In a snapshot |
|---|---|---|
| `root` | `/` | yes |
| `home` | `/home` | no |
| `snapshots` | `/.snapshots` | no |
| `var_log`, `var_cache`, `var_tmp` | `/var/log`, `/var/cache`, `/var/tmp` | no |
| `var_lib_flatpak`, `var_lib_containers`, `var_lib_libvirt_images` | under `/var/lib` | no |

A rollback changes the system, never personal files, logs, Flatpaks, containers or VM disks.

**Why `/boot` is separate.** Fedora's signed GRUB can only save its state on ext4, asks for a LUKS password as plain text, and does not read every LUKS2 setup. With `/boot` apart, Plymouth shows the only prompt. The price: a snapshot boots only with a kernel that is still on `/boot`. `duxova-snapshot sync` pairs each snapshot with the newest kernel both have and hides the rest. dnf keeps 4 kernels.

## Snapshots

- libdnf5 actions make a snapshot before and after each transaction; Snapper's timers keep 5 hourly, 7 daily and 2 weekly ones.
- `duxova-snapshot-sync.path` refreshes the GRUB submenu when a snapshot appears or goes.
- A snapshot boots read-only with an overlay in memory (`rd.overlay=1`). At login a notification offers to restore it.
- `duxova-snapshot rollback N` replaces `root` with a writable copy and keeps the previous one as `root.old-<time>`.
- `duxova-boot-sync` runs at shutdown and hides kernels that the root of the next boot lacks, also after a restore in Btrfs Assistant.

## Release channels

| Component | Channels |
|---|---|
| shell | stable, git (Copr `duxlabs/dms`, `duxlabs/dms-git`) |
| apps | stable, git (Copr `duxlabs/dux-repo`, `-git` packages) |
| niri | stable (Fedora), latest and git (Copr `yalter/niri`, `yalter/niri-git`) |
| hyprland | stable, git (Copr `lionheartp/Hyprland`) |

Fedora 45 forbids vendor changes by default. `duxova channel` allows them for its own transaction only.

## Third parties

Duxova trusts these outside sources: RPM Fusion, Flathub, and the Coprs above plus `peterwu/rendezvous` (Bibata). The Hyprland, Niri and Bibata repositories are limited to their own packages with `includepkgs`, so they cannot replace anything else.

## Before a public release

- Permission of Dux Labs for the name and the logo.
- Codecs: publish the `CODECS=0` image, or check what may be distributed.
- A signed package repository (Copr) for the Duxova packages; installed systems now get no updates for them.
