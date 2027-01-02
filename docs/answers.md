# Answer file

What somebody chose before the installation, as JSON in UTF-8. Everything except `duxova_answers` is optional: leave
out what you do not know, and the installer asks it. A wrong answer is left out, the rest still counts.

```json
{
  "duxova_answers": 1,
  "unattended": false,
  "came_from": "windows",
  "count": true,
  "system": {
    "language": "nl_NL",
    "time_zone": "Europe/Amsterdam",
    "hostname": "duxova",
    "keyboard": { "layout": "us", "variant": "intl" }
  },
  "user": { "full_name": "Jane Doe", "name": "jane", "password_hash": "$y$j9T$...", "picture": "file:jane.jpg" },
  "desktop": { "window_manager": "niri", "wallpaper": "file:beach.jpg" },
  "screens": [
    { "id": "GSM7707", "scale": 1.5, "position": [0, 0], "size": [3840, 2160], "main": true },
    { "id": "HWP3216", "serial": "CN4321", "scale": 1, "position": [3840, 0], "size": [2560, 1440], "rotation": 0 }
  ],
  "disk": { "erase": true, "serial": "S4EWNX0M", "encrypt": true },
  "wifi": [ { "name": "Home", "password": "correct horse", "security": "wpa", "hidden": false } ],
  "printers": [ { "name": "Office", "uri": "ipp://192.168.1.20/ipp/print", "default": true } ],
  "extras": [ "gaming", "input-ja" ],
  "dux_shell": {
    "settings": { "configVersion": 55, "launcherStyle": "spotlight", "batteryLowThreshold": null },
    "session": { "dockPins": { "dock": [ "dev.duxlabs.files" ] } },
    "plugin_settings": {},
    "plugins": { "lockfileVersion": 1, "plugins": {} },
    "files": { "niri/dms/binds.kdl": "binds { … }" }
  },
  "settings": {
    "power": {
      "plugged_in": { "screen_off": 10, "lock": 15, "sleep": 0 },
      "battery": { "screen_off": 5, "lock": 5, "sleep": 15 }
    },
    "theme": "dark",
    "clock": "24h",
    "temperature": "celsius",
    "first_day_of_week": "monday"
  }
}
```

| Answer | |
|---|---|
| `unattended` | Ask nothing at all. Only in a virtual machine with an empty disk, and only when no question is left |
| `came_from` | The system of the old computer: `windows`, `duxova`, or the `ID` of os-release. Only for the certificate in the welcome window |
| `count` | The new system may say once that it started, with only its version. Without this answer it says nothing |
| `keyboard` | Names of XKB |
| `password_hash` | `mkpasswd` or `openssl passwd -6`. Without it the installer asks for a password |
| `window_manager` | `niri`, `hyprland`, `mango`, `sway`, `labwc`, `scroll`, `miracle` or `umbriel` |
| `picture`, `wallpaper` | JPEG, PNG or WebP in base64, at most 1 and 10 MiB. `answers put` also takes `file:`, a path from the folder of the JSON |
| `screens` | Not in labwc and Miracle WM. The `id` is the maker and product code from the EDID, as in the device path of Windows (`DISPLAY\GSM7707`); without it the scale is for all other screens. `serial` is the text in the EDID, for two screens of the same kind |
| `made_with` | `liftoff` by Duxova Liftoff: the installer shows its rocket at what was filled in |
| `position`, `size` | As the old system had them, in the pixels of the screen and after turning it. Duxova keeps which screens touch and computes its own numbers, and only when it knows every connected screen |
| `rotation` | 0, 90, 180 or 270 degrees counterclockwise |
| `main` | The screen that has the focus at the start; only Niri can choose it |
| `disk.serial` | As `lsblk -o SERIAL` shows it. Without it the disk is selected only if there is just one |
| `disk.passphrase` | Only in encrypted answers or for a virtual machine; otherwise the installer asks for it |
| `extras` | Any of `gaming`, `backup`, `tailscale`, `input-zh`, `input-ja` and `input-ko`. They are installed after the first start, as soon as there is internet |
| `printers` | Printers that need no driver (IPP Everywhere, AirPrint). `uri` is an address with `ipp://` or `ipps://`, or the name with which the printer makes itself known: `dnssd://Office%20Laser._ipps._tcp.local/`. They are set up after the first login, and tried again when they are off. One that needs a driver after all is named in a notification |
| `dux_shell` | From another computer with Dux Shell. `settings`, `session` and `plugin_settings` are its JSON files. A setting that is missing had the default of Dux Shell; `null` keeps that of Duxova, for what belongs to one computer. Icons, cursors, a terminal and apps in the dock that Duxova does not have are left out |
| `dux_shell.plugins` | Its `plugins.lock.json`: these plugins come after the first start, in the same version |
| `dux_shell.files` | Texts for `~/.config`: `niri/config.kdl`, `niri/dms/binds.kdl`, `niri/dms/windowrules.kdl` and `dms/theme.json`. A file that Niri does not read is left out |
| `wifi.security` | `wpa` (also WPA2), `wpa3` or `open` |
| `theme` | `light`, `dark`, or `auto`: dark from 18:00 to 6:00 |
| `power` | Minutes, 0 is never. Dux Shell gets the nearest time that it offers |

## In an ISO or on a stick

```sh
packages/duxova/installer/answers check my.json
packages/duxova/installer/answers put Duxova.iso my.json     # or /dev/sdX
packages/duxova/installer/answers seal Duxova.iso my.json    # encrypted; prints the code (needs python3-cryptography)
packages/duxova/installer/answers show Duxova.iso            # without the secrets
packages/duxova/installer/answers erase Duxova.iso
```

After an installation readable answers are erased from the stick. Encrypted ones stay: they say nothing without the code,
and the same stick serves again.

## Encrypted

Duxova Liftoff encrypts the answers on a stick with a random code, such as `K7PM-4XQD`. A fixed key would protect nothing,
because this source is public.

- Started with the button of Liftoff: the code waits in the UEFI variable `DuxovaLiftoffCode` of this computer, nobody types
  anything, and the installation removes it.
- Any other way: the live session asks for the code before the installer opens. Without it the installer asks everything.

```json
{
  "duxova_answers": 1,
  "system": { "language": "nl_NL", "keyboard": { "layout": "us", "variant": "intl" } },
  "sealed": { "how": "scrypt-17-8-1 aes-256-gcm", "salt": "…", "nonce": "…", "data": "…" }
}
```

`system` is readable to ask for the code in the right language. The code is eight of `23456789ABCDEFGHJKMNPQRSTUVWXYZ`, or twelve
when the passphrase of the disk is in it, used without the dashes. The key is scrypt of it (N = 2^17, r = 8, p = 1, 32 bytes) with `salt` (16 bytes). `data` is the whole answer
file as JSON in AES-256-GCM with `nonce` (12 bytes) and the additional data `duxova-answers-1`, with the tag of 16 bytes behind
it. All three are base64.

What it does not do: eight characters are about 40 bits. Scrypt makes each guess slow, so this holds for a lost stick; it is
not made for somebody with a data center and years. Twelve are about 60 bits, because a passphrase protects more and longer.

## For other programs

The reserved part is the partition with type `3b2f7c64-9a1e-4d0b-8c55-d0c0a7a45001` in the GPT of the ISO. Write
`DUXOVA-ANSWERS`, a line feed and the JSON at its start, and fill the rest with zeros. Nothing else in the ISO changes, and
"Check this drive" still passes.
