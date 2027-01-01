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
  "user": { "full_name": "Jane Doe", "name": "jane", "password_hash": "$y$j9T$..." },
  "desktop": { "window_manager": "niri" },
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
