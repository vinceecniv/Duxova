#!/usr/bin/env bash
# Build the default DMS settings from the stock bar of Dux Shell, plus the
# Software Depot on the right of the main bar and our own defaults. Needs node and
# jq. It overwrites both files: a changed default belongs here too.
# Usage: scripts/import-dms-settings.sh <dux-shell checkout>
set -euo pipefail
spec=${1:?path to a dux-shell checkout}/quickshell/Common/settings/SettingsSpec.js
out=$(cd "$(dirname "$0")/.." && pwd)/packages/duxova/desktop/skel/.config/dms
install -d "$out"
python3 - "$spec" <<'P' | node | jq '{
  barConfigs: (.[0].rightWidgets |= (index("notificationButton") as $i | .[:$i] + ["dankSoftwareDepot"] + .[$i:])
    | .[0].leftWidgets |= map(if . == "launcherButton" then {id: ., enabled: true, launcherLogoMode: "custom",
        launcherLogoCustomPath: "/usr/share/duxova/logo/duxova-logo-white.svg", launcherLogoColorOverride: "primary", launcherLogoBrightness: 0, launcherLogoContrast: 0} else . end)
    | .[0] += {followInterfaceStyle: false, transparency: 0.5}),
  barElevationEnabled: false,
  iconThemeDark: "dux-icons",
  iconThemeLight: "dux-icons",
  cursorSettings: {theme: "Bibata-Modern-Classic", size: 24},
  acPostLockMonitorTimeout: 30,
  batteryPostLockMonitorTimeout: 30,
  dankLauncherV2ShowSourceBadges: false,
  launcherStyle: "spotlight",
  launcherPluginVisibility: {calculator: {allowWithoutTrigger: false}}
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
cat > "$out/plugin_settings.json" <<'J'
{
  "duxova": { "enabled": true },
  "dankSoftwareDepot": { "enabled": true },
  "emojiPicker": { "enabled": true },
  "calculator": { "enabled": true, "calcEngine": "qalc" }
}
J
