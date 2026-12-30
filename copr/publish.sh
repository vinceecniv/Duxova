#!/usr/bin/env bash
# Build our packages in Copr. Publishes: the packages and their sources are public from then on.
# Usage: copr/publish.sh <owner>/<project> [package ...]     needs copr-cli and ~/.config/copr
set -euo pipefail
cd "$(dirname "$0")/.."; project=${1:?owner/project}; shift
all=(dux-fonts mpv-material-osc pywalfox dux-music scroll duxova)
names=("$@"); [ $# -gt 0 ] || names=("${all[@]}")
# duxova is built with our fonts, so those come first; copr-cli waits until each build is done.
for name in "${all[@]}"; do
  [[ " ${names[*]} " == *" $name "* ]] || continue
  build/srpms.sh "$name"
  copr-cli build "$project" out/srpms/"$name"-[0-9]*.src.rpm
done
