#!/usr/bin/env bash
# Pack the newest version of the preinstalled DMS plugins. Usage: fetch-plugins.sh <output tar.gz>
# DEPOT, EMOJI and CALCULATOR (a tag or commit) hold one back, for when the newest does not work.
set -euo pipefail
out=$(realpath -m "${1:?output file}")
repos=https://github.com
# Releases of the Software Depot. The other two put fixes on their main branch long before a tag, if there is one at all.
depot=${DEPOT:-$(git ls-remote --tags --refs $repos/vinceecniv/DuxSoftwareDepot | sed -nE 's|.*refs/tags/(v[0-9]+(\.[0-9]+)*)$|\1|p' | sort -V | tail -1)}
emoji=${EMOJI:-$(git ls-remote $repos/hthienloc/dms-plugins HEAD | cut -f1)}
calculator=${CALCULATOR:-$(git ls-remote $repos/rochacbruno/DankCalculator HEAD | cut -f1)}
: "${depot:?no release found}" "${emoji:?no commit found}" "${calculator:?no commit found}"
echo "plugins: DEPOT=$depot EMOJI=$emoji CALCULATOR=$calculator"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; cd "$work"
mkdir -p plugins/calculator depot hth
curl -fsSL "$repos/vinceecniv/DuxSoftwareDepot/archive/$depot.tar.gz" | tar xz -C depot --strip-components=1
curl -fsSL "$repos/hthienloc/dms-plugins/archive/$emoji.tar.gz" | tar xz -C hth --strip-components=1
curl -fsSL "$repos/rochacbruno/DankCalculator/archive/$calculator.tar.gz" | tar xz -C plugins/calculator --strip-components=1
rm -rf plugins/calculator/{.github,agent_specs,tests,screenshot.png}
rm -rf depot/{docs,screenshots,screenshot.png,.github,CLAUDE.md}
cp -r depot plugins/dankSoftwareDepot
cp -rL hth/emojiPicker plugins/emojiPicker   # -L: its shared code is a link in the collection
tar czf "$out" --owner=0 --group=0 --sort=name plugins
