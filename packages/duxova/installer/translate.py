#!/usr/bin/env python3
"""Put the texts of i18n/<language>.json in the installer files.

Usage: translate.py <output dir>
Writes modules/{welcome,packagechooser_wm,shellprocess_*}.conf, strings.js
(for show.qml), calamares.desktop and DuxovaAbout.qml. JSON is valid YAML, so quoting is safe.
"""
import html, json, sys
from pathlib import Path

here, out = Path(__file__).parent, Path(sys.argv[1])
texts = {f.stem: json.loads(f.read_text()) for f in sorted((here / "i18n").glob("*.json"))}
en = texts.pop("en")
for language, t in texts.items():
    if t.keys() != en.keys(): sys.exit(f"{language}: differs from en in {sorted(t.keys() ^ en.keys())}")
NAMES = {"niri": "Niri", "hyprland": "Hyprland", "mango": "MangoWC", "sway": "Sway", "labwc": "labwc", "scroll": "Scroll",
         "miracle": "Miracle WM", "umbriel": "Umbriel"}
NEEDS_3D = {"niri", "miracle"}  # measured with tests/no-3d.sh


def translated(key, make, indent):
    lines = [f"{key}: {json.dumps(make(en), ensure_ascii=False)}"]
    lines += [f'"{key}[{language}]": {json.dumps(make(t), ensure_ascii=False)}' for language, t in texts.items()]
    return "".join(f"{' ' * indent}{line}\n" for line in lines)


def description(wm):
    mark, key = ("⚠", "needs_3d") if wm in NEEDS_3D else ("✓", "works_without_3d")
    return lambda t: (f"<p>{t[wm + '_about']}</p><p><b>{t['for']}</b> {t[wm + '_for']}</p><p>{t['keys']}</p><p>{mark} {t[key]}</p>")


def introduction(t):
    cell = lambda k: f'<td width="50%"><b>{html.escape(t[k + "_title"])}</b><br>{html.escape(t[k + "_text"])}</td>'
    return (f"<p>{html.escape(t['intro'])}</p><table cellspacing='0' cellpadding='6' width='100%'><tr>{cell('apps')}{cell('wm')}</tr>"
            f"<tr>{cell('back')}{cell('ready')}</tr></table><p style='color:#EFB8C8'>⚠ {html.escape(t['beta'])}</p>")


def write(name, text):
    (out / name).parent.mkdir(parents=True, exist_ok=True); (out / name).write_text(text)


def fill(name, marker, text):
    source = (here / "modules" / name).read_text()
    if source.count(marker) != 1: sys.exit(f"{name}: no {marker}")
    write(f"modules/{name}", source.replace(marker, text))


items = "".join(f"  - id: {wm}\n" + translated("name", lambda t: f"{name} {t['recommended']}" if wm == "niri" else name, 4)
                + translated("description", description(wm), 4)
                + f'    screenshot: "/usr/share/calamares/branding/duxova/wm-{wm}.png"\n' for wm, name in NAMES.items())
fill("packagechooser_wm.conf", "# @LABELS@\n", translated("step", lambda t: t["step"], 2))
source = (out / "modules/packagechooser_wm.conf").read_text(); write("modules/packagechooser_wm.conf", source.replace("# @ITEMS@\n", items))
for job in ("answers", "finish", "erase"): fill(f"shellprocess_{job}.conf", "# @NAME@\n", translated("name", lambda t: t["finishing"], 2))
fill("welcome.conf", "# @INTRODUCTION@\n", translated("introduction", introduction, 0))
slides = {language: [[t[f"slide{i}_title"], t[f"slide{i}_text"]] for i in (1, 8, 2, 3, 4, 5, 6, 7)] for language, t in {"en": en, **texts}.items()}
write("strings.js", ".pragma library\nvar slides = " + json.dumps(slides, ensure_ascii=False)
      + ";\nvar liftoff = " + json.dumps({language: [t[f"liftoff_{k}"] for k in ("filled", "title", "text")] for language, t in {"en": en, **texts}.items()}, ensure_ascii=False) + ";\n")
desktop = (here.parent / "live/calamares.desktop").read_text()
for field, key in (("Name", "app_name"), ("Comment", "app_comment")):
    desktop = desktop.replace(f"{field}={en[key]}\n", f"{field}={en[key]}\n" + "".join(f"{field}[{language}]={t[key]}\n" for language, t in texts.items()))
write("calamares.desktop", desktop)
# The card on Settings > About of Dux Shell.
words = {language: {"intro": t["intro"], "base": t["about_base"], "wm": t["about_wm"], "website": t["about_website"]} for language, t in {"en": en, **texts}.items()}
write("DuxovaAbout.qml", (here.parent / "shell/DuxovaAbout.qml").read_text().replace("@WORDS@", "(" + json.dumps(words, ensure_ascii=False) + ")"))
# Texts that Calamares itself does not have yet, for lrelease.
for f in sorted((here / "i18n/calamares").glob("*.json")):
    contexts = "".join(f"<context><name>{html.escape(name)}</name>" + "".join(
        f"<message><source>{html.escape(s)}</source><translation>{html.escape(t)}</translation></message>" for s, t in messages.items())
        + "</context>" for name, messages in json.loads(f.read_text()).items())
    write(f"lang/calamares-duxova_{f.stem}.ts", f'<?xml version="1.0" encoding="utf-8"?><!DOCTYPE TS><TS version="2.1" language="{f.stem}">{contexts}</TS>\n')

# The welcome window
windows = {f.stem: json.loads(f.read_text()) for f in sorted((here.parent / "shell/i18n").glob("*.json"))}
english = windows["en"]
for language, t in windows.items():  # the installer explains the window managers already
    source = {"en": en, **texts}[language]
    t |= {"wms_title": source["about_wm"], "needs_3d": source["needs_3d"], **{f"wm_{wm}": source[f"{wm}_about"] for wm in NAMES}}
for language, t in windows.items():
    if t.keys() != english.keys(): sys.exit(f"{language}: windows differ from en in {sorted(t.keys() ^ english.keys())}")
    for key, value in t.items():
        if value.count("%1") != english[key].count("%1"): sys.exit(f"{language}: %1 in {key}")
write("Words.js", ".pragma library\nvar all = " + json.dumps(windows, ensure_ascii=False)
      + ';\nfunction forLocale(name) { return all[name.split("_")[0]] || all.en; }\n')
keywords = "welcome;tour;setup;settings;channel;stable;git;niri;hyprland;nvidia;steam;snapshot;restore;rollback;btrfs;backup;encryption;passphrase;luks;tpm;pin;"
lines = ["[Desktop Entry]", "Type=Application", "Exec=dms ipc call duxova welcome", "Icon=duxova-logo", "Terminal=false", "Categories=System;", f"Keywords={keywords}"]
for field, key in (("Name", "window_name"), ("Comment", "welcome_comment")):
    lines += [f"{field}={english[key]}"] + [f"{field}[{language}]={t[key]}" for language, t in windows.items() if language != "en"]
# So that the names of its pages find it too.
lines += [f"Keywords[{language}]={keywords}" + "".join(t[key] + ";" for key in ("snapshots_title", "restore", "tab_backup", "disk_title", "hint_disk")) for language, t in windows.items() if language != "en"]
# For the notification in a snapshot, which is a shell script: one text per line, in this order.
for language, t in windows.items():
    write(f"snapshot-notify/{language}", "".join(t[key] + "\n" for key in ("snap_booted", "snap_booted_text", "restore", "restored", "failed")))
    write(f"extras-notify/{language}", "".join(t[key] + "\n" for key in ("extras_came", "relogin_note", "printers_came", "printers_self", "printers_self_text")))
# The launcher of Dux Shell lists apps by file name, and this window belongs at the end.
write("zz-duxova-welcome.desktop", "\n".join(lines) + "\n")
