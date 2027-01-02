import base64, contextlib, importlib.machinery, importlib.util, io, json, os, struct, sys, tempfile, unittest
from pathlib import Path
from unittest import mock
sys.dont_write_bytecode = True
here = Path(__file__).parent
loader = importlib.machinery.SourceFileLoader("answers", str(here / "answers"))
a = importlib.util.module_from_spec(importlib.util.spec_from_loader("answers", loader)); loader.exec_module(a)
import yaml

HASH = "$y$j9T$abcdefgh$0123456789abcdefghijklmnopqrstuvwxyzABCDEFG"
FULL = {"duxova_answers": 1, "unattended": True,
        "system": {"language": "nl_NL", "time_zone": "Europe/Amsterdam", "hostname": "pc-thuis", "keyboard": {"layout": "us", "variant": "intl"}},
        "user": {"full_name": "Test Persoon", "name": "testp", "password_hash": HASH}, "desktop": {"window_manager": "niri"},
        "extras": ["gaming", "input-ja"], "disk": {"erase": True, "encrypt": True, "passphrase": "geheim zin"},
        "wifi": [{"name": "Café; 5", "password": " a\\b;c=d ", "security": "wpa"}],
        "settings": {"power": {"plugged_in": {"screen_off": 10, "sleep": 0}, "battery": {"lock": 4}}, "theme": "light", "clock": "24h", "first_day_of_week": "monday"}}
JPG, PNG = b"\xff\xd8\xff\xe0photo", b"\x89PNG\r\n\x1a\nphoto"
encoded = lambda data: base64.b64encode(data).decode()
PAGES = {"welcome", "locale", "keyboard", "packagechooser@wm", "partition", "users"}


def image(folder, size=65536):
    """A disk with a partition table in which the third partition is ours."""
    path = Path(folder) / "iso"; table = bytearray(128 * 4); first = 128
    table[256:272] = a.PARTITION.bytes_le; table[288:304] = struct.pack("<QQ", first, first + size // 512 - 1)
    header = bytearray(512); header[:8] = b"EFI PART"; header[72:88] = struct.pack("<QII", 2, 4, 128)
    path.write_bytes((b"\0" * 512 + bytes(header) + bytes(table)).ljust(first * 512, b"x") + b"\0" * size + b"end"); return path


class Place(unittest.TestCase):
    def setUp(self): t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.iso = image(t.name)
    def test_there_and_back(self):
        before = self.iso.read_bytes(); self.assertIsNone(a.read(self.iso))
        a.write(self.iso, a.pack(FULL)); self.assertEqual(a.read(self.iso), FULL)
        a.write(self.iso, b""); self.assertEqual(self.iso.read_bytes(), before)  # nothing else was touched, nothing stays
    def test_too_large(self):
        with self.assertRaises(ValueError): a.write(self.iso, b"x" * 65537)
        self.assertTrue(self.iso.read_bytes().endswith(b"end"))
    def test_other_disk(self):
        self.iso.write_bytes(b"\0" * 20000); self.assertIsNone(a.read(self.iso))
        with self.assertRaises(ValueError): a.write(self.iso, b"x")


class Passphrase(unittest.TestCase):
    def test_waits_for_the_choice_of_a_disk(self):
        config, done, _ = a.installer({"disk": {"encrypt": True, "passphrase": "geheim zin"}}, None, False)
        self.assertEqual(config["partition"], {"preCheckEncryption": True, "initialPassphrase": "geheim zin"}); self.assertNotIn("partition", done)
        self.assertNotIn("initialPassphrase", a.installer({"disk": {"encrypt": False, "passphrase": "geheim zin"}}, None, False)[0]["partition"])


class Sealed(unittest.TestCase):
    """Encrypted answers, and the live session that opens them."""
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.folder = Path(t.name); self.iso = image(t.name)
        self.sealed = a.seal(FULL, "ABCD2345"); a.write(self.iso, a.pack(self.sealed)); self.used = []
        for name, value in (("LOCKED", self.folder / "run/locked"), ("CODE_VARIABLE", self.folder / "code"), ("live_disk", lambda: self.iso),
                            ("use", lambda answers, started=False: self.used.append((answers, started)))):
            p = mock.patch.object(a, name, value); p.start(); self.addCleanup(p.stop)
        p = mock.patch.object(a.subprocess, "run"); p.start(); self.addCleanup(p.stop)
    def run_(self, *arguments, text=""):
        out = io.StringIO()
        with mock.patch.object(sys, "stdin", io.StringIO(text)), contextlib.redirect_stdout(out), contextlib.redirect_stderr(out): return a.main(list(arguments)), out.getvalue()
    def test_says_nothing(self):
        raw = self.iso.read_bytes()
        for secret in ("testp", "Test Persoon", "geheim", "Caf", HASH, "pc-thuis", "Amsterdam"): self.assertNotIn(secret.encode(), raw)
        self.assertEqual(self.sealed["system"], {"language": "nl_NL", "keyboard": {"layout": "us", "variant": "intl"}})
        self.assertNotEqual(a.seal(FULL, "ABCD2345")["sealed"]["data"], self.sealed["sealed"]["data"])
    def test_code(self):
        self.assertEqual(a.unseal(self.sealed, " abcd-2345 "), FULL)
        for wrong in ("ABCD2346", "", "ABCD234", "ABCD-234O", "ABCD23456", "ABCD-2345-ABCD"):
            with self.subTest(wrong), self.assertRaises(a.WrongCode): a.unseal(self.sealed, wrong)
        changed = {"sealed": self.sealed["sealed"] | {"data": encoded(b"x" * 40)}}
        with self.assertRaises(a.WrongCode): a.unseal(changed, "ABCD2345")
    def test_asks(self):
        self.run_("live"); self.assertTrue(a.LOCKED.exists()); self.assertNotIn("sealed", self.used[0][0]); self.assertNotIn("user", self.used[0][0])
        self.assertEqual(self.run_("open", text="ZZZZ-2345\n"), (3, "wrong code\n")); self.assertTrue(a.LOCKED.exists()); self.assertEqual(len(self.used), 1)
        self.assertEqual(self.run_("open", text="abcd-2345\n")[0], 0); self.assertFalse(a.LOCKED.exists()); self.assertEqual(self.used[1], (FULL, True))
    def test_goes_on_without(self): self.run_("live"); self.run_("skip"); self.assertFalse(a.LOCKED.exists()); self.assertEqual(len(self.used), 1)
    def test_code_of_this_computer(self):
        a.CODE_VARIABLE.write_bytes(b"\7\0\0\0ABCD2345"); self.run_("live")
        self.assertEqual(self.used, [(FULL, False)]); self.assertFalse(a.LOCKED.exists()); self.assertTrue(a.CODE_VARIABLE.exists())  # until it is installed
        before = self.iso.read_bytes(); self.assertEqual(self.run_("erase")[0], 0)
        self.assertFalse(a.CODE_VARIABLE.exists()); self.assertEqual(self.iso.read_bytes(), before)
    def test_code_of_another_stick(self): a.CODE_VARIABLE.write_bytes(b"\7\0\0\0ABCD2346"); self.run_("live"); self.assertTrue(a.LOCKED.exists())
    def test_command(self):
        file = self.folder / "a.json"; file.write_text(json.dumps(FULL)); code = self.run_("seal", str(self.iso), str(file))[1].strip()
        self.assertRegex(code, r"^[2-9A-Z]{4}(-[2-9A-Z]{4}){2}$"); self.assertEqual(a.unseal(a.read(self.iso), code), FULL)  # long: there is a passphrase
        file.write_text(json.dumps({k: v for k, v in FULL.items() if k != "disk"})); self.assertRegex(self.run_("seal", str(self.iso), str(file))[1], r"^[2-9A-Z]{4}-[2-9A-Z]{4}\n$")
        self.assertIn("(encrypted)", self.run_("show", str(self.iso))[1])


class Sound(unittest.TestCase):
    def test_full_is_good(self): good, bad = a.sound(FULL); self.assertEqual(bad, []); self.assertEqual(good, FULL)
    def test_one_wrong_answer_leaves_the_rest(self):
        good, bad = a.sound(FULL | {"system": {"language": "nl_NL", "time_zone": "Europe/../../etc/passwd", "hostname": "Pc Thuis"}, "new": 1})
        self.assertEqual(good["system"], {"language": "nl_NL"}); self.assertEqual(len(bad), 3); self.assertEqual(good["user"], FULL["user"])
    def test_other_version(self): self.assertEqual(a.sound(FULL | {"duxova_answers": 2})[0], {})
    def test_types(self):
        for wrong in ({"system": []}, {"user": "x"}, {"wifi": {}}, {"wifi": ["x"]}, {"settings": {"power": 3}}, {"unattended": "yes"}, {"disk": {"erase": "false"}}):
            with self.subTest(wrong): self.assertTrue(a.sound({"duxova_answers": 1} | wrong)[1])
    def test_networks_without_password(self):
        good, bad = a.sound({"duxova_answers": 1, "wifi": [{"name": "a"}, {"name": "b", "security": "open"}, {"name": "c", "password": "kort"}]})
        self.assertEqual([n["name"] for n in good["wifi"]], ["b"]); self.assertTrue(bad)
    def test_no_new_lines(self):
        for wrong in ({"wifi": [{"name": "a\n[b]", "security": "open"}]}, {"user": {"full_name": "a\nb"}}, {"user": {"full_name": "a:0:0"}}, {"user": {"name": "a\n"}}):
            with self.subTest(wrong): self.assertTrue(a.sound({"duxova_answers": 1} | wrong)[1])
    def test_secrets_are_hidden(self):
        shown = json.dumps(a.without_secrets(FULL))
        for secret in (HASH, "geheim", "a\\\\b"): self.assertNotIn(secret, shown)


class Installer(unittest.TestCase):
    def go(self, change=None, disk="/dev/sda", hands_off=False): return a.installer(a.sound(FULL | (change or {}))[0], disk, hands_off)
    def test_everything_but_the_confirmation(self):
        config, done, settings = self.go(); self.assertEqual(set(done), PAGES); self.assertEqual(settings, {})
        self.assertEqual(config["partition"]["initialDevice"], "/dev/sda")
        for page in ("welcome", "locale"): self.assertEqual(config[page]["geoip"], {"style": "none"})  # the network does not know better
    def test_empty_virtual_machine(self):
        _, done, settings = self.go(hands_off=True); self.assertIn("summary", done); self.assertEqual(settings, {"prompt-install": False})
    def test_not_by_itself_with_a_question_left(self):
        for change in ({"user": {"name": "x"}}, {"disk": {"erase": True, "encrypt": True}}, {"disk": {"erase": True}}, {"system": {"language": "nl_NL"}}):
            with self.subTest(change): _, done, settings = self.go(change, hands_off=True); self.assertNotIn("summary", done); self.assertEqual(settings, {})
    def test_never_a_disk_that_was_not_meant(self):
        config, done, _ = self.go(disk=None); self.assertNotIn("initialPartitioningChoice", config["partition"]); self.assertNotIn("partition", done)
        config, done, _ = self.go({"disk": {"encrypt": False}}); self.assertNotIn("initialPartitioningChoice", config["partition"]); self.assertNotIn("partition", done)
    def test_which_disk(self):
        one, two = {"path": "/dev/sda", "serial": "A1"}, {"path": "/dev/sdb", "serial": None}
        self.assertEqual(a.choose_disk({}, [one]), "/dev/sda"); self.assertIsNone(a.choose_disk({}, [one, two])); self.assertIsNone(a.choose_disk({}, []))
        self.assertEqual(a.choose_disk({"serial": "A1"}, [two, one]), "/dev/sda"); self.assertIsNone(a.choose_disk({"serial": "B"}, [one]))
    def test_nothing_answered(self): self.assertEqual(a.installer({}, "/dev/sda", True), ({}, [], {}))
    def test_configuration_files(self):
        with tempfile.TemporaryDirectory() as t:
            folder = Path(t); (folder / "modules").mkdir(); (folder / "settings.conf").write_text((here / "settings.conf").read_text())
            for f in (here / "modules").glob("*.conf"): (folder / "modules" / f.name).write_text(f.read_text())
            a.configure(folder, *self.go(hands_off=True))
            main = yaml.safe_load((folder / "settings.conf").read_text()); auto = {(i["module"], i["id"]) for i in main["instances"] if i.get("autoProceed")}
            self.assertEqual(auto, {(p.split("@")[0], p.split("@")[-1]) for p in PAGES | {"summary"}}); self.assertFalse(main["prompt-install"])
            self.assertEqual(len(main["sequence"]), 3); self.assertEqual(main["instances"][0]["config"], "packagechooser_wm.conf")
            partition = folder / "modules/partition.conf"; self.assertEqual(partition.stat().st_mode & 0o777, 0o600)
            self.assertEqual(yaml.safe_load(partition.read_text())["luksGeneration"], "luks2")  # the rest stays
            self.assertEqual(yaml.safe_load((folder / "modules/users.conf").read_text())["passwordRequirements"], {"minLength": 1})


class Liftoff(unittest.TestCase):
    def test_what_the_installer_shows(self):
        main = yaml.safe_load((here / "settings.conf").read_text())
        self.assertEqual([p.replace("@", "_") for p in main["sequence"][0]["show"]], [*a.STEPS, "summary"])
        with tempfile.TemporaryDirectory() as t, mock.patch.multiple(a, BRANDING=Path(t), configure=mock.DEFAULT, live_system=mock.DEFAULT, write_wallpaper=mock.DEFAULT, write_networks=mock.DEFAULT, disks=lambda: []), \
                mock.patch.object(Path, "stat"), mock.patch.object(Path, "mkdir"), mock.patch.object(Path, "touch"), mock.patch.object(Path, "chmod"), mock.patch.object(Path, "write_text", autospec=True) as wrote, contextlib.redirect_stdout(io.StringIO()):
            answers = {"duxova_answers": 1, "system": FULL["system"], "user": {"full_name": "A", "name": "a"}}
            a.use(answers); self.assertFalse([c for c in wrote.call_args_list if c.args[0].name == "liftoff.js"])
            a.use(answers | {"made_with": "liftoff"}); self.assertEqual([c.args[1] for c in wrote.call_args_list if c.args[0].name == "liftoff.js"], [".pragma library\nvar steps = [0, 1, 2, 5];\n"])


class System(unittest.TestCase):
    def setUp(self): t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.root = Path(t.name)
    def test_networks(self):
        a.write_networks(FULL["wifi"], self.root); path = self.root / "duxova-1.nmconnection"; self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        lines = path.read_text().splitlines()
        self.assertIn("psk=\\sa\\\\b;c=d\\s", lines); self.assertIn("ssid=" + "".join(f"{b};" for b in "Café; 5".encode()), lines); self.assertIn("key-mgmt=wpa-psk", lines)
        self.assertNotIn("security", a.connection({"name": "x", "security": "open"})); self.assertIn("key-mgmt=sae", a.connection({"name": "x", "security": "wpa3", "password": "12345678"}))
    def test_keyboard(self):
        x = self.root / "etc/X11/xorg.conf.d"; x.mkdir(parents=True); (x / "00-keyboard.conf").write_text('  Option "XkbLayout" "us"\n  Option "XkbModel" "pc105"\n')
        a.live_system({"keyboard": {"layout": "de", "variant": "nodeadkeys"}}, self.root)
        self.assertEqual((x / "00-keyboard.conf").read_text(), '  Option "XkbLayout" "de"\n  Option "XkbVariant" "nodeadkeys"\n  Option "XkbModel" "pc105"\n')
    def test_time_zone(self):
        (self.root / "etc").mkdir(); (self.root / "etc/localtime").write_text("old"); a.live_system({"time_zone": "Europe/Berlin"}, self.root)
        self.assertEqual(os.readlink(self.root / "etc/localtime"), "/usr/share/zoneinfo/Europe/Berlin")
    def test_times(self):
        self.assertEqual([a.closest(m) for m in (0, 10, 4, 0.1, 1440)], [0, 600, 180, 15, 10800])
    def test_dux(self):
        self.assertEqual(a.dux(FULL["settings"]), ({"acMonitorTimeout": 600, "acSuspendTimeout": 0, "batteryLockTimeout": 180, "clockFormat": "24h", "firstDayOfWeek": 1}, {"isLightMode": True, "themeModeAutoEnabled": False}))
        self.assertEqual(a.dux({"theme": "auto"})[1], {"themeModeAutoEnabled": True})
        self.assertEqual(a.dux({}), ({}, {}))
    def test_installed(self):
        home = self.root / "home/testp"; (home / ".config/dms").mkdir(parents=True); (home / ".local/state/dms").mkdir(parents=True); (self.root / "etc").mkdir()
        (self.root / "etc/passwd").write_text(f"testp:x:{os.getuid()}:{os.getgid()}::/home/testp:/bin/bash\n")
        (home / ".config/dms/settings.json").write_text('{"launcherStyle": "spotlight"}'); state = self.root / "answers.json"; state.write_text(json.dumps(FULL))
        with mock.patch.object(a, "Path", lambda p: state if p == "/run/duxova/answers.json" else Path(p)): a.installed(self.root, "testp")
        shell = json.loads((home / ".config/dms/settings.json").read_text()); self.assertEqual((shell["launcherStyle"], shell["acMonitorTimeout"]), ("spotlight", 600))
        self.assertTrue(json.loads((home / ".local/state/dms/session.json").read_text())["isLightMode"])
        self.assertEqual(json.loads((self.root / "var/lib/duxova/extras.json").read_text()), {"user": "testp", "extras": ["gaming", "input-ja"]})
        self.assertFalse((self.root / "var/lib/duxova/printers.json").exists())
    def test_printers(self):
        sound = lambda uri: a.sound({"duxova_answers": 1, "printers": [{"name": "Café", "uri": uri}]})
        for uri in ("ipp://192.168.1.20/ipp/print", "ipps://printer.local:631/ipp/print", "ipp://[fe80::1]/ipp/print", "dnssd://HP%20LaserJet%20(6BBE7E)._ipps._tcp.local/?uuid=36d47b8c-4b42-38d7-7749-7c97169fbe6a", "dnssd://Old._ipp._tcp.local/"):
            with self.subTest(uri): good, bad = sound(uri); self.assertEqual(bad, []); self.assertEqual(good["printers"][0]["uri"], uri)
        for uri in ("ipp://jane:secret@server/ipp", "usb://HP/LaserJet", "file:///etc/passwd", "ipp://a/b?x=1", "-o", "dnssd://A._printer._tcp.local/", "ipp://a b/", "socket://10.0.0.1", "ipp://a/\n"):
            with self.subTest(uri): good, bad = sound(uri); self.assertEqual(good["printers"], []); self.assertTrue(bad)
        self.assertEqual(a.sound({"duxova_answers": 1, "printers": [{"name": "A"}]})[0]["printers"], [])
        a.write_printers(sound("ipp://a/")[0], self.root, "testp"); file = self.root / "var/lib/duxova/printers.json"
        self.assertEqual(json.loads(file.read_text()), {"user": "testp", "printers": [{"name": "Café", "uri": "ipp://a/"}]})

    def test_count(self):
        file = self.root / "var/lib/duxova/count"
        for answers in ({}, {"count": False}, a.sound({"duxova_answers": 1, "count": "yes"})[0]): a.write_count(answers, self.root); self.assertFalse(file.exists())
        a.write_count(a.sound({"duxova_answers": 1, "count": True})[0], self.root); self.assertTrue(file.exists())
    def test_came_from(self):
        for good in ("windows", "opensuse-tumbleweed", "duxova"): self.assertEqual(a.sound({"duxova_answers": 1, "came_from": good})[0]["came_from"], good)
        for bad in ("../x", "Windows 11", "", "a" * 41, 5): self.assertNotIn("came_from", a.sound({"duxova_answers": 1, "came_from": bad})[0])
        a.write_journey({"came_from": "windows"}, self.root); self.assertEqual((self.root / "var/lib/duxova/came-from").read_text(), "windows\n")


class Personal(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.root = Path(t.name); self.home = self.root / "home/testp"; self.owner = (os.getuid(), os.getgid())
        for folder in (".config/niri/dms", ".local/state/dms"): (self.home / folder).mkdir(parents=True)
    def screen(self, connector, maker, product, mode):
        folder = self.root / "drm" / f"card1-{connector}"; folder.mkdir(parents=True)
        letters = [ord(c) - 64 for c in maker]; number = letters[0] << 10 | letters[1] << 5 | letters[2]
        (folder / "edid").write_bytes((b"\0\xff\xff\xff\xff\xff\xff\0" + number.to_bytes(2, "big") + product.to_bytes(2, "little")).ljust(128, b"\0")); (folder / "modes").write_text(mode)
    def test_images(self):
        for good in (JPG, PNG, b"RIFF1234WEBPx"): self.assertTrue(a.image(100)(encoded(good)))
        for bad in (encoded(b"<svg>"), "no base64!", encoded(JPG + b"x" * 200), 5, ""): self.assertFalse(a.image(100)(bad))
    def test_an_image_next_to_the_answers(self):
        (self.root / "me.png").write_bytes(PNG); file = self.root / "a.json"; file.write_text('{"duxova_answers": 1, "user": {"picture": "file:me.png"}}')
        good, bad = a.sound(a.from_disk(file)); self.assertEqual(bad, []); self.assertEqual(good["user"]["picture"], encoded(PNG)); self.assertNotIn(encoded(PNG), json.dumps(a.without_secrets(good)))
    def test_wallpaper(self):
        session = self.home / ".local/state/dms/session.json"; session.write_text('{"terminalOverride": "kitty"}')
        a.write_wallpaper({"desktop": {"wallpaper": encoded(JPG)}}, self.home, Path("/home/testp"), self.owner)
        self.assertEqual(json.loads(session.read_text()), {"terminalOverride": "kitty", "wallpaperPath": "/home/testp/.local/share/backgrounds/wallpaper.jpg"})
        self.assertEqual((self.home / ".local/share/backgrounds/wallpaper.jpg").read_bytes(), JPG)
    def test_settings_of_dux_shell(self):
        config, state = self.home / ".config", self.home / ".local/state/dms/session.json"; (config / "dms").mkdir(); inside = Path("/home/testp")
        for folder in ("usr/share/icons/Bibata", "usr/share/applications", "usr/bin"): (self.root / folder).mkdir(parents=True)
        for file in ("usr/share/applications/org.gnome.Maps.desktop", "usr/bin/kitty"): (self.root / file).touch()
        (config / "dms/settings.json").write_text('{"launcherStyle": "spotlight", "acPostLockMonitorTimeout": 30, "iconThemeDark": "dux-icons", "cursorSettings": {"theme": "Bibata", "size": 24}}')
        (config / "dms/plugin_settings.json").write_text('{"duxova": {"enabled": true}}'); state.write_text('{"wallpaperPath": "/usr/share/a.jpg"}')
        (config / "niri/config.kdl").write_text("ours"); (config / "niri/dms/binds.kdl").write_text("ours")
        came = {"settings": {"configVersion": 55, "acPostLockMonitorTimeout": None, "batteryLowThreshold": None, "iconThemeDark": "Papirus", "cursorSettings": {"theme": "Gone", "size": 32}},
                "session": {"wallpaperPath": None, "terminalOverride": "ghostty", "dockPins": {"dock": ["dms_settings", "org.gnome.maps", "steam", "gone", {"id": "1", "apps": ["gone"]}, {"id": "2", "apps": ["gone", "steam"]}]}},
                "plugin_settings": {"weather": {"enabled": True}}, "plugins": {"lockfileVersion": 1, "plugins": {"weather": {}}},
                "files": {"niri/config.kdl": "broken", "niri/dms/binds.kdl": "mine", "dms/theme.json": "{}"}}
        answers = {"duxova_answers": 1, "extras": ["gaming"], "dux_shell": came}; self.assertEqual(a.sound(answers)[1], [])
        self.assertNotIn("Papirus", json.dumps(a.without_secrets(answers)))
        with mock.patch.object(a, "niri_reads", lambda path: path.read_text() != "broken"), contextlib.redirect_stderr(io.StringIO()): a.write_shell(answers, self.root, self.home, inside, self.owner)
        # Our launcher style is gone: the old computer had the default of Dux Shell.
        self.assertEqual(json.loads((config / "dms/settings.json").read_text()), {"configVersion": 55, "acPostLockMonitorTimeout": 30, "iconThemeDark": "dux-icons",
                         "cursorSettings": {"theme": "Bibata", "size": 32}, "customThemeFile": "/home/testp/.config/dms/theme.json"})
        self.assertEqual(json.loads(state.read_text()), {"wallpaperPath": "/usr/share/a.jpg", "dockPins": {"dock": ["dms_settings", "org.gnome.maps", "steam", {"id": "2", "apps": ["steam"]}]}})
        self.assertEqual(json.loads((config / "dms/plugin_settings.json").read_text()), {"duxova": {"enabled": True}, "weather": {"enabled": True}})
        self.assertEqual((config / "niri/config.kdl").read_text(), "ours"); self.assertEqual((config / "niri/dms/binds.kdl").read_text(), "mine")
        a.write_extras(answers, self.root, "testp"); self.assertEqual(json.loads((self.root / "var/lib/duxova/extras.json").read_text())["extras"], ["plugins", "gaming"])
    def test_without_dux_shell_nothing_changes(self):
        state = self.home / ".local/state/dms/session.json"; state.write_text('{"terminalOverride": "gone"}'); before = state.read_text()
        a.write_shell({}, self.root, self.home, Path("/home/testp"), self.owner); self.assertFalse((self.home / ".config/dms").exists()); self.assertEqual(state.read_text(), before)
    def test_only_known_files(self):
        good, bad = a.sound({"duxova_answers": 1, "dux_shell": {"files": {"../.bashrc": "x", "dms/theme.json": "{}"}}})
        self.assertEqual(good["dux_shell"], {"files": {"dms/theme.json": "{}"}}); self.assertEqual(len(bad), 1)
    def test_picture(self):
        a.write_picture({"user": {"picture": encoded(PNG)}}, self.root, "testp"); base = self.root / "var/lib/AccountsService"
        self.assertEqual((base / "icons/testp").read_bytes(), PNG); self.assertIn("Icon=/var/lib/AccountsService/icons/testp\n", (base / "users/testp").read_text())
    def test_screens(self):
        self.screen("DP-1", "GSM", 0x7707, "3840x2160\n1920x1080\n"); self.screen("eDP-1", "AUO", 0x12, "1920x1200\n"); (self.root / "drm/card1-DP-2").mkdir(); (self.root / "drm/card1-DP-2/edid").write_bytes(b"")
        found = a.displays(self.root / "drm"); self.assertEqual([(s["name"], s["id"], s["size"]) for s in found], [("DP-1", "GSM7707", (3840, 2160)), ("eDP-1", "AUO0012", (1920, 1200))])
        scales = lambda answers: {k: v["scale"] for k, v in a.plan(answers, found, "niri").items()}
        self.assertEqual(scales([{"id": "GSM7707", "scale": 1.5}]), {"DP-1": 1.5}); self.assertEqual(scales([{"scale": 1.25}, {"id": "GSM7707", "scale": 2}]), {"DP-1": 2, "eDP-1": 1.25}); self.assertEqual(scales([]), {})
        with mock.patch.object(a, "LIVE_DISPLAYS", self.root / "drm"): a.write_screens({"screens": [{"id": "GSM7707", "scale": 1.5}]}, self.home, self.owner)
        self.assertEqual((self.home / ".config/niri/dms/outputs.kdl").read_text(), 'output "DP-1" {\n    scale 1.5\n}\n')
    def test_whole_pixels(self):
        self.assertEqual(a.whole(1.5, 3840, 2160), 1.5); self.assertEqual(a.whole(1.25, 1920, 1080), 1.25)
        for width, height in ((1920, 1080), (2256, 1504), (1366, 768)):
            value = a.whole(1.75, width, height); self.assertAlmostEqual(width / value % 1, 0, places=6); self.assertAlmostEqual(height / value % 1, 0, places=6)
    def test_not_every_window_manager(self): self.assertIsNone(a.screen_config("labwc", {"DP-1": {"scale": 2}})); self.assertIsNone(a.screen_config("niri", {}))
    def test_one_failure_keeps_the_rest(self):
        (self.root / "etc").mkdir(); (self.root / "etc/passwd").write_text(f"testp:x:{self.owner[0]}:{self.owner[1]}::/home/testp:/bin/bash\n"); (self.home / ".local/state/dms/session.json").write_text("{broken")
        state = self.root / "answers.json"; state.write_text(json.dumps({"settings": {"theme": "light"}, "user": {"picture": encoded(PNG)}}))
        with mock.patch.object(a, "Path", lambda p: state if p == "/run/duxova/answers.json" else Path(p)), contextlib.redirect_stderr(io.StringIO()): a.installed(self.root, "testp")
        self.assertTrue((self.root / "var/lib/AccountsService/icons/testp").exists())


def display(name, code="AAA0001", size=(1920, 1080), serial=""): return {"name": name, "id": code, "size": size, "serial": serial}
def was(code, position, size=(1920, 1080), **more): return {"id": code, "position": list(position), "size": list(size), "scale": 1, **more}


class Arrangement(unittest.TestCase):
    def places(self, answers, found, wm="niri"): return {n: s.get("position") for n, s in a.plan(answers, found, wm).items()}
    two = [display("DP-1", "AAA0001", (3840, 2160)), display("DP-2", "BBB0002")]
    def test_no_gap_after_the_scale(self):
        self.assertEqual(self.places([was("AAA0001", (0, 0), (3840, 2160), scale=1.5, main=True), was("BBB0002", (3840, 0))], self.two), {"DP-1": (0, 0), "DP-2": (2560, 0)})
    def test_left_of_the_main_screen_and_level_at_the_bottom(self):
        self.assertEqual(self.places([was("AAA0001", (0, 0), (3840, 2160), scale=1.5, main=True), was("BBB0002", (-1920, 1080))], self.two), {"DP-1": (1920, 0), "DP-2": (0, 360)})
    def test_above(self):
        self.assertEqual(self.places([was("AAA0001", (0, 0), (3840, 2160), scale=2, main=True), was("BBB0002", (960, -1080))], self.two), {"DP-1": (0, 1080), "DP-2": (480, 0)})
    def test_turned(self):
        plan = a.plan([was("AAA0001", (1080, 0), (3840, 2160), scale=2, main=True), was("BBB0002", (0, 0), (1080, 1920), rotation=90)], self.two, "niri")
        self.assertEqual(plan["DP-2"], {"scale": 1, "rotation": 90, "position": (0, 0)}); self.assertEqual(plan["DP-1"]["position"], (1080, 0))
    def test_three_in_a_row(self):
        found = [*self.two, display("DP-3", "CCC0003")]; answers = [was("CCC0003", (5760, 0)), was("BBB0002", (3840, 0)), was("AAA0001", (0, 0), (3840, 2160), scale=2, main=True)]
        self.assertEqual(self.places(answers, found), {"DP-1": (0, 0), "DP-2": (1920, 0), "DP-3": (3840, 0)})
    def test_an_unknown_or_loose_screen_leaves_it_to_the_window_manager(self):
        self.assertEqual(self.places([was("AAA0001", (0, 0), (3840, 2160)), was("BBB0002", (3840, 0))], [*self.two, display("DP-3", "CCC0003")]), {"DP-1": None, "DP-2": None})
        self.assertEqual(self.places([was("AAA0001", (0, 0), (3840, 2160)), was("BBB0002", (9000, 0))], self.two), {"DP-1": None, "DP-2": None})
        self.assertEqual(self.places([was("AAA0001", (0, 0), (3840, 2160)), was("BBB0002", (0, 0))], self.two), {"DP-1": None, "DP-2": None})
    def test_two_of_the_same(self):
        answers = [was("AAA0001", (0, 0), serial="L"), was("AAA0001", (1920, 0), serial="R")]
        self.assertEqual(self.places(answers, [display("DP-1", serial="R"), display("DP-2", serial="L")]), {"DP-1": (1920, 0), "DP-2": (0, 0)})
        self.assertEqual(self.places(answers, [display("DP-1"), display("DP-2")]), {"DP-1": (0, 0), "DP-2": (1920, 0)})
        self.assertEqual(self.places([was("AAA0001", (0, 0), scale=2)], [display("DP-1"), display("DP-2")]), {"DP-1": None, "DP-2": None})
    def test_what_each_window_manager_reads(self):
        chosen = {"DP-1": {"scale": 1.5, "rotation": 90, "position": (10, 20), "main": True}}; text = {wm: (a.screen_config(wm, chosen) or ("", ""))[1].strip() for wm in a.WINDOW_MANAGERS}
        self.assertEqual(text["niri"], 'output "DP-1" {\n    scale 1.5\n    transform "90"\n    position x=10 y=20\n    focus-at-startup\n}')
        self.assertEqual(text["hyprland"], 'hl.monitor({ output = "DP-1", mode = "preferred", position = "10x20", scale = 1.5, transform = 1 })')
        self.assertEqual(text["mango"], "monitor_rule=name:^DP-1$,scale:1.5,x:10,y:20,rr:1"); self.assertEqual(text["sway"], "output DP-1 scale 1.5 transform 270 position 10 20")
        self.assertEqual(text["umbriel"], '[output.DP-1]\nscale = 1.5\ntransform = "90"\nposition = [10, 20]')
    def test_format(self):
        for wrong in ({"rotation": 45}, {"rotation": True}, {"position": [1]}, {"position": [1, 2.5]}, {"size": [0, 5]}, {"scale": 9}, {"id": "GSM-7707"}):
            with self.subTest(wrong): self.assertTrue(a.sound({"duxova_answers": 1, "screens": [wrong]})[1])
        self.assertEqual(a.sound({"duxova_answers": 1, "screens": [was("AAA0001", (-5, 0), serial="x", rotation=90, main=True)]})[1], [])


class Commands(unittest.TestCase):
    def test_a_broken_file_is_no_crash(self):
        with tempfile.TemporaryDirectory() as t:
            iso = image(t); a.write(iso, a.MAGIC + b"{broken")
            with contextlib.redirect_stderr(io.StringIO()): self.assertEqual(a.main(["show", str(iso)]), 1)
    def test_put_refuses_a_wrong_file(self):
        with tempfile.TemporaryDirectory() as t:
            iso = image(t); file = Path(t) / "a.json"; file.write_text('{"duxova_answers": 1, "wrong": 1}')
            with contextlib.redirect_stderr(io.StringIO()): self.assertEqual(a.main(["put", str(iso), str(file)]), 1)
            self.assertIsNone(a.read(iso))


if __name__ == "__main__": unittest.main()
