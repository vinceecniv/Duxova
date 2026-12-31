#!/usr/bin/env bash
# Build the default DMS settings from the stock bar of Dux Shell, plus the
# Software Depot on the right of the main bar. Needs node and jq.
# Usage: scripts/import-dms-settings.sh <dux-shell checkout>
set -euo pipefail
spec=${1:?path to a dux-shell checkout}/quickshell/Common/settings/SettingsSpec.js
out=$(cd "$(dirname "$0")/.." && pwd)/packages/duxova/desktop/skel/.config/dms
install -d "$out"
python3 - "$spec" <<'P' | node | jq '{
  barConfigs: (.[0].rightWidgets |= (index("notificationButton") as $i | .[:$i] + ["dankSoftwareDepot"] + .[$i:])),
  iconThemeDark: "dux-icons",
  iconThemeLight: "dux-icons",
  cursorSettings: {theme: "Bibata-Modern-Classic", size: 24},
  acPostLockMonitorTimeout: 30,
  batteryPostLockMonitorTimeout: 30
}' > "$out/settings.json"
import sys
src = open(sys.argv[1]).read()
start = src.index("def:", src.index("    barConfigs: {")) + 4
depth = 0
for end in range(start, len(src)):
    depth += src[end] in "[{"
    depth -= src[end] in "]}"
    if depth == 0 and src[end] == "]":
        break
print("console.log(JSON.stringify(" + src[start:end + 1] + "))")
P
printf '{\n  "dankSoftwareDepot": { "enabled": true },\n  "emojiPicker": { "enabled": true }\n}\n' > "$out/plugin_settings.json"
