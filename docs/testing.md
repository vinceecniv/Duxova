# Testing

Unit tests of the snapshot and `duxova` tools run in every package build.

```sh
tests/run.sh live      # boot the ISO, screenshots in out/shots
tests/run.sh install   # unattended install to a virtual disk, then boot it
```

Both use KVM inside the builder container.

Parts of it by hand, with a second VM (`soft` here) next to the one in the window:

```sh
WINDOW=1 tests/run.sh up       # the container for all VMs; WINDOW=1 allows --window
tests/gui-install.sh soft      # encrypted install through the installer window
tests/gui-boot.sh soft         # unlock, log in, make `vm.py exec` work
SEAL=1 tests/answers.sh my.json usb  # the same with encrypted answers; prints the code for the window
tests/answers.sh my.json       # install with an answer file (docs/answers.md), from an ISO or `usb`
tests/niri-shot.sh soft out/shots/a.png [greeter]
tests/dms-includes.sh          # does Dux Shell accept our default configs?
```

`tests/vm.py` drives a VM: `podman exec duxova-vm python3 /src/tests/vm.py <start|shot|key|type|click|move|scroll|exec|quit> --name soft`.

- `shot` only works for VMs started with `--no-gl`, and Niri stays black there. Use `niri-shot.sh` for Niri.
- The live session needs `--mem` 3600 or more, an installed system 2800.
- After running an ISO, remove `/vm/<name>.vars` before booting the installed disk.
- New packages in a running VM: serve `out/repo` with `python3 -m http.server` in the container, add it as a repo at `http://10.0.2.2:<port>` and run `dnf upgrade --setopt=allow_vendor_change=1 --repo=<name> "duxova-*"`. Then `restorecon /etc/ld.so.cache`, and `systemctl --user restart dms` as the user.

Test an answer file with encryption and without: the installer then waits for other things.

`tests/windows-disk.sh` makes a disk that looks like one with Windows; start with it as `--disk`, or as `--disk2` next to an empty one.

A second screen (`SECOND=1`) is a second graphics card without 3D. Duxova arranges it, but Niri does not draw on it.

The pictures of README.md, in `docs/pictures/`, are from an encrypted VM of 1920x1080 with an invented user: `SIZE=1920x1080 tests/answers.sh`, then `start --size 1920x1080`. `tests/film.py` films the start for `boot.webp`; `ffmpeg -c:v libwebp_anim` makes one file of it.
