# Answer file

What somebody chose before the installation, as JSON in UTF-8. Everything except `duxova_answers` is optional: leave
out what you do not know, and the installer asks it. A wrong answer is left out, the rest still counts.

```json
{
  "duxova_answers": 1,
  "unattended": false,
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
| `keyboard` | Names of XKB |
| `password_hash` | `mkpasswd` or `openssl passwd -6`. Without it the installer asks for a password |
| `window_manager` | `niri`, `hyprland`, `mango`, `sway`, `labwc`, `scroll`, `miracle` or `umbriel` |
| `picture`, `wallpaper` | JPEG, PNG or WebP in base64, at most 1 and 10 MiB. `answers put` also takes `file:`, a path from the folder of the JSON |
| `screens` | Not in labwc and Miracle WM. The `id` is the maker and product code from the EDID, as in the device path of Windows (`DISPLAY\GSM7707`); without it the scale is for all other screens. `serial` is the text in the EDID, for two screens of the same kind |
| `position`, `size` | As the old system had them, in the pixels of the screen and after turning it. Duxova keeps which screens touch and computes its own numbers, and only when it knows every connected screen |
| `rotation` | 0, 90, 180 or 270 degrees counterclockwise |
| `main` | The screen that has the focus at the start; only Niri can choose it |
| `disk.serial` | As `lsblk -o SERIAL` shows it. Without it the disk is selected only if there is just one |
| `disk.passphrase` | For a virtual machine. Leave it out on a stick: the file is readable, and the installer asks for it |
| `wifi.security` | `wpa` (also WPA2), `wpa3` or `open` |
| `power` | Minutes, 0 is never. Dux Shell gets the nearest time that it offers |

## In an ISO or on a stick

```sh
packages/duxova/installer/answers check my.json
packages/duxova/installer/answers put Duxova.iso my.json     # or /dev/sdX
packages/duxova/installer/answers show Duxova.iso            # without the secrets
packages/duxova/installer/answers erase Duxova.iso
```

## For other programs

The reserved part is the partition with type `3b2f7c64-9a1e-4d0b-8c55-d0c0a7a45001` in the GPT of the ISO. Write
`DUXOVA-ANSWERS`, a line feed and the JSON at its start, and fill the rest with zeros. Nothing else in the ISO changes, and
"Check this drive" still passes.
