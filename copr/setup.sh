#!/usr/bin/env bash
# Create the Copr project, once. Usage: copr/setup.sh <owner>/<project>
set -euo pipefail
project=${1:?owner/project}
# Rawhide is where the next Fedora comes from: with it, that release is built before it is out.
copr-cli create "$project" --chroot fedora-45-x86_64 --chroot fedora-rawhide-x86_64 \
  --follow-fedora-branching on --appstream off --enable-net off \
  --description "Packages of Duxova, a Fedora-based distribution around Dux Shell" \
  --instructions "Part of a Duxova installation. Not meant for other systems."
# From the next build on, Duxova looks here for updates. Commit this file, publish the packages, then make the ISO.
cd "$(dirname "$0")/.."
sed "s|@PROJECT@|$project|" copr/duxova.repo.in > packages/duxova/tools/repos/duxova.repo
echo "Wrote packages/duxova/tools/repos/duxova.repo"
