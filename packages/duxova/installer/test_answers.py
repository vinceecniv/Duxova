import contextlib, importlib.machinery, importlib.util, io, json, os, struct, sys, tempfile, unittest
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
        "disk": {"erase": True, "encrypt": True, "passphrase": "geheim zin"},
        "wifi": [{"name": "Café; 5", "password": " a\\b;c=d ", "security": "wpa"}],
        "settings": {"power": {"plugged_in": {"screen_off": 10, "sleep": 0}, "battery": {"lock": 4}}, "theme": "light", "clock": "24h", "first_day_of_week": "monday"}}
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
            self.assertEqual(yaml.safe_load((folder / "modules/users.conf").read_text())["passwordRequirements"], {"minLength": 6})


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
        self.assertEqual(a.dux(FULL["settings"]), ({"acMonitorTimeout": 600, "acSuspendTimeout": 0, "batteryLockTimeout": 180, "clockFormat": "24h", "firstDayOfWeek": 1}, {"isLightMode": True}))
        self.assertEqual(a.dux({}), ({}, {}))
    def test_installed(self):
        home = self.root / "home/testp"; (home / ".config/dms").mkdir(parents=True); (home / ".local/state/dms").mkdir(parents=True); (self.root / "etc").mkdir()
        (self.root / "etc/passwd").write_text(f"testp:x:{os.getuid()}:{os.getgid()}::/home/testp:/bin/bash\n")
        (home / ".config/dms/settings.json").write_text('{"launcherStyle": "spotlight"}'); state = self.root / "answers.json"; state.write_text(json.dumps(FULL))
        with mock.patch.object(a, "Path", lambda p: state if p == "/run/duxova/answers.json" else Path(p)): a.installed(self.root, "testp")
        shell = json.loads((home / ".config/dms/settings.json").read_text()); self.assertEqual((shell["launcherStyle"], shell["acMonitorTimeout"]), ("spotlight", 600))
        self.assertTrue(json.loads((home / ".local/state/dms/session.json").read_text())["isLightMode"])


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
