#!/usr/bin/env bash
# Pack the preinstalled DMS plugins at pinned commits. Usage: fetch-plugins.sh <output tar.gz>
set -euo pipefail
out=$(realpath -m "${1:?output file}")
depot_tag=v2.9.1
emoji_commit=a5bcc5ab52cda12d728a009af80cbfdfb20c7bca
calculator_commit=de63b2a40b823d6c08fb17dcf772251cf697e1e6
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; cd "$work"
mkdir -p plugins/calculator depot hth
curl -fsSL "https://github.com/vinceecniv/DuxSoftwareDepot/archive/refs/tags/$depot_tag.tar.gz" | tar xz -C depot --strip-components=1
curl -fsSL "https://github.com/hthienloc/dms-plugins/archive/$emoji_commit.tar.gz" | tar xz -C hth --strip-components=1
curl -fsSL "https://github.com/rochacbruno/DankCalculator/archive/$calculator_commit.tar.gz" | tar xz -C plugins/calculator --strip-components=1
rm -rf plugins/calculator/{.github,agent_specs,tests,screenshot.png}
rm -rf depot/{docs,screenshots,screenshot.png,.github,CLAUDE.md}
cp -r depot plugins/dankSoftwareDepot
cp -rL hth/emojiPicker plugins/emojiPicker   # -L: its shared code is a link in the collection
tar czf "$out" --owner=0 --group=0 --sort=name plugins
