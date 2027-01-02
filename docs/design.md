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
| niri | stable (Copr `yalter/niri`; Fedora is behind and the config needs 26.12) and git (`yalter/niri-git`) |
| hyprland | stable, git (Copr `lionheartp/Hyprland`) |
| umbriel | stable (Copr `lavishdearth/umbriel`), git (Copr `hubleyku/noctalia`, needs x86-64-v3) |

Fedora 45 forbids vendor changes by default. `duxova channel` allows them for its own transaction only.

## Changes for existing users

A new installation gets our defaults; from then on they belong to the user. The question for each change: is it broken
for everybody, or do we like it better?

| Change | Example | Existing users |
|---|---|---|
| A taste | A half transparent bar | Never |
| A fix in our own files | The logo of Dux Shell in the welcome window | With the package. Prefer this one |
| A fix in their settings | The launcher logo, dark on dark | Only where exactly our old default still is |
| Another app instead of one we offer | A successor of Pika Backup | Keep what they have; offer the new one. Never convert or remove |

`desktop/user-update fix` does the third, before Dux Shell starts, once per user and per fix. It keeps the old file in
`~/.local/state/duxova`. Every fix gets a test that an own choice stays.

Messages are in `shell/notices.json`, with their texts in `shell/i18n`; the format is described in `desktop/user-update`.

| Level | For | Shown |
|---|---|---|
| `news` | Something new | Only under "What is new" in the welcome window |
| `change` | Something works differently now | Also one notification, once |
| `offer` | A new app, not installed by itself | One notification, and a button to install under "What is new" until the app is there or somebody declines. It stays under Extras |
| `action` | Something breaks unless the user acts | Also a notification that stays, at each login until `when` no longer holds |

At most one notification per login. New users do not get older messages. The messages come with the package, so they
cannot warn about an update before it is installed; that would need a file online.

## Welcome window

At the first login it is a tour with "Next" along every page. Opened later it has a list of pages at the left, like the
Settings of Dux Shell, and a row of icons when it is narrow. It follows their design: only titles on the grey background, all
other text in cards, and a page with a back arrow instead of a dialog. Snapshots and backups are one page, so that
nobody takes a snapshot for a backup of their files. The launcher has one entry for
all of it, with the names of the pages as keywords. The version under the
logo is that of `duxova-desktop`, which the window is part of.

## Plugins

Every build of `duxova` takes the newest Software Depot (release), Emoji Picker and Calculator (main branch, where
fixes are long before a tag). The build prints the versions; with those as `DEPOT=`, `EMOJI=` or `CALCULATOR=` before
`build/build-rpms.sh duxova` one is held back. Nobody reviews these changes for us, so test the plugins before a release.

## Vendors

dnf keeps an installed package with its vendor. When another repository starts to carry a package of ours, its
updates are skipped from then on. This happened with Dux Music: ours stayed at 0.1.1 while Dux Labs had 0.2.0.

- We only build what no enabled repository has. `build/stage-root.sh` stops when a package with `Vendor: Duxova` is also in one of them, Fedora and RPM Fusion included.
- Then: remove our package, delete its RPM from `out/repo`, and add a file like `release/50-duxova-dux-music.conf` that lets installed systems change the vendor of that one package. `allow_vendor_change` stays off.
- Compare the dependencies. Dux Music only suggests `pipewire-utils` and `yt-dlp`, so `duxova-desktop` requires them. Look at the names of its files too: the `.desktop` file had another name, which `mimeapps.list` uses.
- `dnf repoquery --requires` also reads source packages. Add `--arch=x86_64,noarch`, or build requirements such as `golang` seem to be requirements of the program.

## Third parties

Duxova trusts these outside sources: RPM Fusion, Flathub, and the Coprs above plus `peterwu/rendezvous` (Bibata). The Hyprland, Niri, Umbriel and Bibata repositories are limited to their own packages with `includepkgs`, so they cannot replace anything else.

## Before a public release

- Permission of Dux Labs for a name that contains "Dux": asked on 31 December 2026, no answer yet. The logo is our own.
- Codecs: the public image has them, by choice of the owner, as Arch-based distributions and Bazzite do. The formats have patents in some countries; when somebody objects, `CODECS=0` makes an image without them.
- A signed package repository for the Duxova packages; installed systems now get no updates for them. `copr/setup.sh` and `copr/publish.sh` are ready for a Copr project.
- Our specs set `Vendor: Duxova`. Without it dnf would skip every update from Copr, silently: packages on the ISO have no vendor, those of Copr do, and Fedora 45 does not change vendors by itself.

## Logo

A D with a new star (*nova*) in it, with the round corners of Material 3. The files are in `packages/duxova/branding/logo`:

| File | Use |
|---|---|
| `duxova-logo.svg`, `-light` | The mark, on dark and on light |
| `duxova-wordmark-dark.svg`, `-light` | The mark with the name |
| `duxova-logo-white.svg`, `duxova-name-white.svg` | The mark and the name apart, to tint: `shell/plugin/Wordmark.qml` puts them together |
| `duxova-icon.svg` | App icon and avatar |
| `duxova-logo-mono.svg`, `-symbolic` | One colour; the symbolic one follows the theme of the desktop |

`branding/logo.py pack` draws them again. `branding/logo.py spinner` draws the loading shape of the boot screen. Installed copies are in `/usr/share/duxova/logo`.

## Live session

- **Scale.** labwc shows every screen at 100%, which is tiny on a sharp one. `live/scale-screens` gives each screen a scale before the installer opens: from its lines (4K is 200%) and from its size, because a laptop is smaller and closer than a monitor. It leaves room for the installer, and sets each screen once, so that a choice in Dux Settings stays. Only for the live session: an installed Niri chooses its own.
- **Card on the background.** Dux Shell has no icons on the desktop. `Live.qml` of our plugin shows a card behind the windows instead: back to the installer, and turn off or restart. It is not a widget of Dux Shell, which somebody could move or remove, and which would be in the settings after an installation.
- **Turning off.** The bar also has a power button here, which stays in sight next to the installer. Its menu only has turn off and restart: log out and lock lead to a login screen for which nobody has a password. The background has no menu of labwc, because its Exit would end the installation.
- **One installer.** The card brings an open installer to the front. `start-installer` holds a lock, so a second one never starts.

## Installer texts

All texts of our own in the installer are in `packages/duxova/installer/i18n/<language>.json`, in the
sixteen languages of the Software Depot. `translate.py` puts them in the module configuration, the
slideshow, the launcher and the About card, and stops the build when a language misses a text.
Calamares brings its own translations for most of the rest; `i18n/calamares` fills what it lacks in Dutch, Portuguese and Vietnamese, and has the texts that our patches add.

## Answer file

Somebody can make the choices before the installation; [answers.md](answers.md) has the format. It is for all of
Duxova, not only for Calamares:

| When | What reads it |
|---|---|
| Start of the live session (`live-setup`) | Language, keyboard and Wi-Fi of the session, and the configuration of Calamares |
| Installation | Calamares: pages with an answer go by, the others ask as usual |
| After it (`shellprocess@answers`) | Settings of Dux Shell, wallpaper, photo and the scale of the screens for the new account. `networkcfg` brings the Wi-Fi along |

- **Place.** The last partition of the ISO, 16 MiB, found through the partition table. So one way works for a stick and for an ISO in a virtual machine. `build/implant-md5.py` leaves it out of "Check this drive".
- **Words.** The file says "screen off after 10 minutes" and not `acMonitorTimeout`, so that it survives a change in Dux Shell.
- **No accent colour.** Dux Shell takes its colours from the wallpaper and has much more choice; that is for the user to discover.
- **Screens.** The EDID tells which screen is which, on every system. Windows counts positions in pixels and Wayland after the scale, so `arrange` keeps the neighbours and not the numbers. Sway and Scroll turn clockwise, the others counterclockwise.
- **Login screen.** The photo is there at once, through AccountsService. The wallpaper follows after the first login (`duxova-greeter-sync`).
- **Private.** Duxova Liftoff encrypts the answers on a stick with a random code per stick. Its start button hands the code to the installer through a UEFI variable; otherwise the live session asks for it. A fixed key would be in this public source. Encrypted answers stay on the stick after an installation, readable ones are erased.
- **Visible.** With answers of Liftoff the installer shows its rocket at each step that was filled in, and at the first slide. Not as a wallpaper: the window covers that, and it does not say which steps.
- **Safe.** An answer that is missing or wrong is asked. The disk is selected only when it is the only one, or has the serial number in the file. Erasing always needs a confirmation, except in a virtual machine with an empty disk.
- **Counting.** Fedora counts the systems that run (see Privacy in README.md). What happens before that, the way from Liftoff to the first start, we count ourselves, as sums by day without an identifier: `functions/api/count.js` of duxova-website. On unless somebody turns it off in Liftoff, where it is always in sight; that choice comes along in the answers, so who installs without Liftoff is not counted there. `COUNT_URL` in `tools/duxova` and `countUrl` in Liftoff are empty until the site is online, and then nothing is sent. Fill them in together with the text about privacy in README.md.
- **Certificate.** The first page of the first tour congratulates who moved, in the colours of the certificate itself (later it is under More, as an ordinary card). The browser opens beside it, so the tour stays where it was. For that the window of Duxova is tiled, unlike those of Dux Shell: a rule with its title in the config of each window manager. In Niri it starts in the middle, half as wide as the screen, and a second window makes it two halves. The button opens duxova.com/certificate/ with the name, the old system, the version, the date and the language in the address (repository duxova-website). A page, and not a picture on the stick: its design can change without a new Duxova, and the link can be shared. Nothing goes there before the button is pressed. `CERTIFICATE` in `tools/duxova` is empty until the page is online, and without it there is no card.
- **Secrets.** The password of the account is a hash, and the passphrase of the disk only goes on a stick encrypted, with a longer code.
- **Printers.** Only those that work without a driver come along, by their name on the network or their address. Drivers of Windows do not work here, and a queue that half works is worse than none. CUPS asks the printer itself what it can do, so that it must be on: `duxova-extras.timer` tries again for about two weeks of use, and only while somebody is logged in, who then also hears which one needs attention. The queue has the name that CUPS would give it, or a print dialog shows the same printer twice.
- **Extras.** Steam, Pika Backup, Tailscale and typing Chinese, Japanese or Korean come after the first start, from `duxova-extras.timer`: an installation that waits for a download of 1 GB, or fails without internet, helps nobody. Turning the computer off stops a download, and waits for an installation. The Microsoft fonts are not among them, because somebody has to accept their license, and the NVIDIA driver is not, because the new computer can be another one and Secure Boot asks for a code.
- **Patches of Calamares.** 0016 goes past a page once, so Back works; 0017 takes a hash as password; 0018 selects a disk; 0019 darkens the window behind a dialog; 0020 asks for full colors. Calamares 3.4.2 has `autoProceed` itself, with the same name; then 0016 can go if Back works there.

## One system per disk

Duxova is for people who need their computer every day, so we only support what keeps working.

| Situation | Decision |
|---|---|
| One whole disk | Supported, and the only normal route |
| Windows or another system on another disk | Allowed, without support. Duxova has its own EFI partition and leaves the other disk alone |
| Two systems on one disk | Not supported and not offered |
| Manual partitioning | Stays, marked "for experienced users, without support" |

Two systems on one disk share an EFI partition that Windows made, often of 100 MB. An update of Windows can change the
order of starting, BitLocker can ask for its recovery key, and making a partition smaller can lose files. That goes wrong
months later, for somebody who does not know why. Who doubts can try Duxova from the stick or in a virtual machine.

`oneSystemPerDisk` in `partition.conf` (patch 0021) takes away "Install alongside" and "Replace a partition". The choice to
erase names the systems on that disk, which `os-prober` finds, and so does the last question before the installation.
A disk with something we do not know is called "everything on this disk", never empty.

## Settings of another Dux Shell

Duxova Liftoff takes along what somebody made of Dux Shell (`dux_shell` in docs/answers.md). Dux Shell has a list of what its own
profiles never contain; Liftoff follows it, except for what is about a person: mouse, night light, place and time limits.
The installer replaces our defaults instead of adding to them, because Dux Shell does not write a setting that is at its default.
It leaves out what Duxova does not have, and a Niri file that Niri does not read.

## Passwords

Any length is fine, for the account and for the disk. A weak one gets a warning that says what it is worth, and the choice
is that of the user: refusing makes people write `Welcome1`. Weak is shorter than 8, only digits and shorter than 12, or
fewer than 4 different characters. The same rule is in the installer (patch 0022), the Duxova app, `duxova passphrase` and
Duxova Liftoff. The PIN code keeps its minimum of 6.

## Background

`branding/wallpaper.py` draws the default background of Dux Shell (its "dank" composition) with the
Duxova logo in place of that of Dux Shell. Shapes come from dux-qml-common (MIT), the contour lines
are "Topography" of Hero Patterns (CC BY 4.0).

## About page

Dux Shell has no place for distribution info. `duxova-shell-dir` runs before `dms.service`, makes a
hard-linked copy of the unpacked interface with one extra card on Settings > About, and points
`DMS_SHELL_DIR` at it. When the page no longer has the expected shape, or anything else fails, Dux
Shell starts with its own interface.

## Snapshots

`tests/rollback.sh` starts a snapshot from the boot menu, makes it the system and checks files in
the system and in /home. The menu file is read through `${prefix}`: a GRUB submenu does not see
variables that are not exported.

## Encryption

On by default in the installer. KPMcore 26.12 formats LUKS2 with 4096-byte sectors, which cryptsetup
refuses for a partition whose size is not a multiple of that; patch 0008 rounds it down. Test with a
disk of 40 GiB (does not fit by itself) and not only with one that happens to fit.

The TPM is opt-in, in the Duxova window under Disk and startup. The passphrase keeps working with both ways:

- `duxova tpm pin`, recommended for a laptop: a short code at startup. The chip counts wrong codes and then refuses
  for a while, so a thief with the whole computer cannot guess it.
- `duxova tpm auto`: nothing to type. The key is bound to PCR 7, so to Secure Boot and its keys. That protects a disk
  that is taken out, not a whole computer that is stolen: `/boot` is not encrypted and the initramfs is not signed, so
  a changed one gets the key too. Binding to the initramfs as well (PCR 9) would ask for the passphrase after every
  kernel and for every snapshot in the boot menu. Refused without Secure Boot, when the firmware measures nothing
  (PCR 7 is zero), and together with automatic login, which would leave nothing between a thief and the files.

systemd asks for the PIN code again and again until the chip locks itself. `duxova-ask-password` cancels the question
after three wrong codes; then systemd asks for the passphrase, which somebody who forgot the PIN code needs.

`duxova passphrase remove` gives the disk an empty passphrase, which systemd tries by itself (`try-empty-password` in
`/etc/crypttab`). Nothing is protected then, and the window says so. Decrypting for real means rewriting the whole
disk of a running system; this takes seconds and setting a passphrase undoes it.

Neither notices a changed `/boot` when the owner types the code afterwards; only a signed UKI would.

The page tells what is missing, with a restart into the firmware settings: no TPM 2.0, or Secure Boot off. Turning on
Secure Boot later is fine, as shim, GRUB and the kernel are signed by Fedora. It changes PCR 7, so a PIN code from
before has to be set again. With the NVIDIA driver `duxova nvidia --secure-boot` has to make and enroll its key first.

One password at startup: with automatic login of Dux Shell (Settings > Greeter) the disk's passphrase or PIN code is all
there is to type; the lock screen still asks for the password. Such a login has no password for the keyring.
`keyring-unlock` takes what was typed at startup from the kernel's keyring, where systemd keeps it for 2.5 minutes,
and gives it to oo7 only if it is the login password too.

systemd asks for the passphrase and the PIN code in English only, the latter as "LUKS2 token PIN". The dracut module `46duxova-prompt` changes the text of the
question before systemd's own agent shows it; that agent still does the asking, so a mistake in ours gives the
English question and not a disk that stays shut. The language is that of `/etc/locale.conf` when the initramfs
is made, so a change shows after the next kernel. Two things Plymouth needs there: the `C.UTF-8` locale, which
it only takes over if `nl/LC_MESSAGES/plymouth.mo` exists, and for Chinese, Japanese and Korean a font. That
is one of 10 KB with only the letters of the question (`branding/boot-prompt.py`).

## Boot menu

Fedora's `menu_auto_hide=1`: GRUB skips the menu when the last start was good, which
`grub-boot-success.timer` records two minutes after login. After a failed start the menu shows, with a
countdown of eight dots: GRUB redraws only once a second, so a bar would jump. It then waits 15 seconds
instead of 3 (`13_duxova_menu`), because somebody has to choose. An update is one entry there, "Before: ...";
snapper's second snapshot of the pair is the state that is already running.

## Desktop defaults

`branding/wallpapers.py` makes `session.json`: four designs for Dux Shell's own wallpaper drawing (so they
follow the colors and light/dark) and the pins of the dock. The login screen reads its own copy, put there by
`duxova-greeter.conf` (tmpfiles, only if absent); `dms-greeter sync` replaces it with the user's.
Dux Calendar runs without a tray icon (`dankcal/ui-settings.json`). Dux Files starts hidden at login through its
own `dfiles.service`, so its window opens at once.

Firefox gets the colors from Pywalfox: Dux Shell writes them and calls `/usr/bin/pywalfox`; the add-on comes from
addons.mozilla.org by policy at the first start and can be turned off. `60-duxova-ddc.rules` gives the person at
the computer the I2C buses of display adapters, for the brightness of external monitors.

## How the welcome window works

A daemon plugin of Dux Shell in `packages/duxova/shell/plugin`, so it takes its widgets and colors.
`dms ipc call duxova welcome` opens it, `... snapshots` on that page. It reuses
Dux Shell's own parts and texts (`qs.Modals.Greeter`, `SettingsLayoutPicker`). Texts: `shell/i18n`, 16 languages, turned into
`Words.js` and the launcher entries by `installer/translate.py`. Changes go through `pkexec` to the
`duxova` and `duxova-snapshot` commands, which do the work and also run in a terminal.

"Make default" sets the compositor of the login screen, and the session in its memory for the user who asked:
it goes by the last session of each user, so without that it kept starting the old one.

"Report a problem" shows what `duxova report` prints, in a field that can be edited, and copies it for the form
in `.github/ISSUE_TEMPLATE`. Too long for a link, and nothing is sent by itself. `anonymous()` takes out names,
addresses, networks, serial numbers and paths in the home folder; the journal is limited to the system and the
desktop, because other programs and containers can print anything.

## Btrfs maintenance

Fedora ships `btrfsmaintenance` with its timers off, while Btrfs Assistant shows its settings as if they
run. The installer turns them on: balance monthly (data only; block groups at most 10% full), scrub
monthly, defrag never (it would break the sharing between snapshots and multiply their size). Trim is
Fedora's weekly `fstrim.timer`; crypttab gets `discard`, or it would do nothing on an encrypted disk.

Snapshots of `/`: before and after every dnf transaction (the last 20), hourly (5), daily (7), weekly (2).
No monthly ones: an old system snapshot holds on to much space and soon has no kernel left on `/boot`.
`/home` is not in them; they are no backup.

A new app, such as one that Dux Labs brings out later:

1. Add its package to `image/packages.txt`, so that new installations have it. Not to the `Requires` of `duxova-desktop`:
   every existing user would get it with an update.
2. Add an `offer` to `shell/notices.json` and its two texts to `shell/i18n`. `duxova app` installs only what is in that list.
3. Those who use what it replaces get an offer with a text of its own, through an opposite `when`. What they have stays.
4. Look whether it needs a port in the firewall, and whether it has a git version: then it also belongs in `COMPONENTS`
   of `tools/duxova`.

## Applications

One app per job, and Dux Shell's own page where it has one. Printers: Dux settings, so no
`system-config-printer`. PDF: Firefox (reads, fills in, signs, prints), so no Papers. Calculator: a
launcher plugin (`= 12 cm to inch`) on `qalc`, so no GNOME Calculator. Images: Loupe stays, as Dux
Files has a preview only. Video: mpv with `mpv-material-osc`; Dux Music needs mpv anyway and starts it
without scripts.

Colors reach mpv and Btrfs Assistant through matugen templates in `~/.config/matugen/config.toml`,
which Dux Shell runs on each theme change. Btrfs Assistant runs as root and gets the result as a Qt
`-stylesheet`. Microsoft's fonts are offered in the welcome window; their license needs a yes.
The buttons of `mpv-material-osc` call `zenity`, which shows the file window of Dux Files.

Firefox: bookmarks for a new profile come from `distribution.ini`, which Firefox applies once, so the user
can delete them; the `Bookmarks` policy would put them back at each start. The file belongs to the Firefox
package, so a file trigger adds our part again after each update. The first start opens the Dux site;
Mozilla's privacy notice comes as a bar instead of a tab.

LocalSend needs port 53317 open, or a phone does not see the computer. `duxova-firewall.path` opens it in the default zone
when LocalSend (Flathub, for the whole system) is installed, and closes it when it is removed. Not open for everybody: most
people do not use it. It happens once per installation, so who closes the port keeps it closed.

## Welcome window, wallpapers and small choices

- The welcome window has a System step: `duxova channel` and `duxova wm` with buttons. `duxova info` tells it the state, and one job runs at a time. The texts about the window managers come from the installer (`translate.py`).
- While an install runs, closing the window only hides it; a notification tells how it ended. The `duxova` command holds off shutdown and sleep meanwhile.
- Our wallpapers exist only as designs that Dux Shell draws, not also as pictures: two places with the same wallpapers, of which one does not follow the theme, was confusing.
- Dux Files lists every mounted disk unless udisks ignores it, so the installer writes a udev rule (`61-duxova-boot.rules`) with `UDISKS_IGNORE` for `/boot`. `x-gvfs-hide` does not help there.
- The launcher on Mod and Mod+Space is the Spotlight style (`launcherStyle`); the button in the bar has its own menu.
- The LUKS mapper is named `duxova`, so the passphrase question shows no long disk id.
- `build/stage-root.sh` empties the files of `/var/log` but keeps the folders. A service that has to make its own folder again gives it the wrong SELinux label; `tuned-ppd` (power profiles) then fails, only with SELinux enforcing. Test installs with SELinux on.
- GTK 3 apps that are open follow light and dark because Dux Shell changes `gtk-theme`, and it only does so with its own copy of adw-gtk3 in `~/.local/share/themes`. Our plugin has Dux Shell make that copy once ("Apply GTK colors" in its settings) and again when adw-gtk3 was updated; `gtk3-theme-due` decides. The import in `gtk-3.0/gtk.css` of the skeleton shows who uses these colors; Dux Shell removes it then.
- Tailscale is installed but its service is off: without an account it already contacts `log.tailscale.com` and takes 30 MB of memory. `duxova tailscale on`, or the button in the welcome window, turns it on and makes the user its operator; Dux Settings then shows its page.
- No `switcheroo-control`: it has no window and Dux Shell does not use it (it starts apps on an NVIDIA card with `prime-run`).
- Snapshots: room is `compsize` of the system with the snapshots minus without, since they share most data. That takes a minute with many snapshots, so the last result is kept in `/var/cache/duxova` and shown at once; it measures again when the list changed or after a day. `snapshot-space` has its own polkit action, so looking needs no password.
- fastfetch: a shell function shows the logo as an image in kitty, from the icon that matugen colors. Other icons have a background and keep one set of colors; the logo has none and follows light and dark. The config keeps the logo as text, because fastfetch shows that of Fedora when it cannot draw an image (console, no pixel size).
- Terminal: `desktop/shell.sh` (in `/etc/profile.d`) has the prompt, fzf, zoxide and the `ll`, `la`, `lt` aliases. No starship: Fedora lacks it and its Copr was a year behind in December 2026.
- The welcome window is called "Duxova" in the launcher, as it is useful later too.
- Login screen: the list of sessions is a widget of Dux Greeter with a switch in the settings. Our plugin turns it on when a second session file appears in `/usr/share/wayland-sessions` and off when one is left; `greeter-settings.json` has it off until the first login.
- Snapshots without one of snapper's own cleanups stay forever; "Keep" clears the cleanup and stores the old one in the userdata. A named snapshot has `duxova-named` there.
- Patch 0012 of Calamares: the scan dialog shows only when the scan takes longer than 0.4 s.
- Patch 0014: under the passphrase, that forgetting it loses the files and what the Duxova app can do later; and the
  translations of the branding win from those of Calamares, so that we can correct them.
- Patch 0015: after a success the last page counts down 15 seconds and restarts. Clearing the checkbox stops it; after
  a failure it never runs.
- Window managers that were not installed come from `/usr/share/duxova/packages` on the disk (`duxova-local.repo`),
  because our metapackages are not online yet.
- Stable or git can be chosen per Dux app. Each app accepts either Qt runtime, but only one of the two can be
  installed; `swaps()` in `tools/duxova` changes the runtime along.
- Our icons follow the theme: `desktop/icon-colors.sed` makes matugen templates of them at build time, and Dux Shell
  writes the result to `~/.local/share/icons` before Dux Icons draws its tiles. Dux Icons itself recolors only
  `dev.duxlabs.*`.
- The launcher button in the bar uses the flat white logo as a custom logo, tinted with the primary color. The "os" logo
  is the tile of Dux Icons there, and tinting a whole tile makes it dark on dark in light mode. Its contrast is 0: the default of Dux Shell, 1, bleaches the tint.
- The bar is half transparent and has no shadow, by choice of the owner. `followInterfaceStyle` is off for it, otherwise
  Dux Shell ignores the transparency of the bar itself.
- Firefox has a globe as its icon, not a fox: Mozilla does not allow changed versions of its logo.
- In virtual machines wlroots sessions get `WLR_NO_HARDWARE_CURSORS=1` (`desktop/vm-cursor`): QEMU with 3D shows the
  hardware cursor upside down.
