#!/usr/bin/env bash
# Everything after a change to packages/duxova: package, root, ISO. Logs in out/.
set -euo pipefail
{  # read all of it before it starts, so that an edit meanwhile does no harm
cd "$(dirname "$0")/.."
podman build -q -t duxova-builder build/ > out/builder.log 2>&1
build/build-rpms.sh "${@:-duxova}" > out/rpms.log 2>&1 || { cat out/rpms.log; exit 1; }
for stage in root iso; do build/build-iso.sh $stage > out/$stage.log 2>&1 || { echo "$stage failed"; grep -E 'install failed|conflicts between|Problem|nothing provides' out/$stage.log | head; tail -5 out/$stage.log; exit 1; }; done
tail -1 out/root.log; tail -1 out/iso.log
exit; }
