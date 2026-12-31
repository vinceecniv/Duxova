#!/usr/bin/env bash
# Does Dux Shell find all its files in our default configs? "included":false means a setup banner in its settings.
# Umbriel only has layout, cursor and windowrules; sway, labwc, scroll and miracle are unknown to it. Needs the dnf cache of an ISO build.
set -euo pipefail
cd "$(dirname "$0")/.."
podman run --rm -i -v duxova-dnf:/d:ro -v "$PWD/packages/duxova/desktop/skel:/skel:ro" duxova-builder bash -s <<'IN'
mkdir /x; cd /x; for f in $(find /d -name "dms-2*.rpm" -o -name "dms-cli-2*.rpm"); do rpm2cpio $f | cpio -idmu --quiet 2> /dev/null; done
useradd u; cp -r /skel/.config /home/u/; chown -R u /home/u /x
check() { c=$1 e=$2; shift 2; for f in "$@"; do printf '%-9s %-18s %s\n' $c $f.$e "$(runuser -u u -- env HOME=/home/u /x/usr/bin/dms config resolve-include $c $f.$e 2>&1 < /dev/null | tail -1 | cut -c1-140)"; done; }
check niri kdl colors layout alttab animations binds outputs cursor input windowrules
check hyprland lua colors outputs layout animations cursor input binds binds-user windowrules
check mangowc conf colors layout animations cursor input outputs windowrules binds
check umbriel toml layout cursor windowrules
IN
