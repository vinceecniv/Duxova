import contextlib, copy, importlib.machinery, importlib.util, io, json, os, sys, tempfile, unittest
from pathlib import Path
from unittest import mock
sys.dont_write_bytecode = True
here = Path(__file__).parent
loader = importlib.machinery.SourceFileLoader("user_update", str(here / "user-update"))
uu = importlib.util.module_from_spec(importlib.util.spec_from_loader("user_update", loader)); loader.exec_module(uu)
SHIPPED = json.loads((here / "skel/.config/dms/settings.json").read_text())
OLD = {"id": "launcherButton", "enabled": True, "launcherLogoMode": "os", "launcherLogoColorOverride": "primary", "launcherLogoBrightness": 0}

class Home(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.home = Path(t.name)
        p = mock.patch.dict(os.environ, {"HOME": t.name, "XDG_CONFIG_HOME": "", "XDG_STATE_HOME": ""}); p.start(); self.addCleanup(p.stop)
        self.settings = self.home / ".config/dms/settings.json"; self.settings.parent.mkdir(parents=True)
        self.state = self.home / ".local/state/duxova"; self.state.mkdir(parents=True)
    def run_(self, f, *args):
        with contextlib.redirect_stdout(io.StringIO()) as out: f(*args)
        return out.getvalue()

class Fixes(Home):
    def put(self, launcher):
        s = copy.deepcopy(SHIPPED); s["barConfigs"][0]["leftWidgets"][0] = launcher
        self.settings.write_text(json.dumps(s)); return s
    def test_old_default_becomes_the_new_one(self):
        self.put(OLD); before = self.settings.read_text(); self.settings.chmod(0o600)
        self.run_(uu.fix)
        self.assertEqual(json.loads(self.settings.read_text()), SHIPPED)
        self.assertEqual(self.settings.stat().st_mode & 0o777, 0o600)
        self.assertEqual((self.state / "settings-before-launcher-logo.json").read_text(), before)
    def test_own_choice_stays(self):
        for own in ("launcherButton", OLD | {"launcherLogoColorOverride": "#ff0000"}, OLD | {"enabled": False}, OLD | {"launcherLogoSizeOffset": 4}):
            with self.subTest(own=own):
                (self.state / "updates.json").unlink(missing_ok=True); self.put(own); before = self.settings.read_text()
                self.run_(uu.fix); self.assertEqual(self.settings.read_text(), before)
    def test_once(self):
        self.put(OLD); self.run_(uu.fix); self.put(OLD); before = self.settings.read_text()
        self.run_(uu.fix); self.assertEqual(self.settings.read_text(), before)
    def test_new_user_has_nothing_to_fix(self):
        text = json.dumps(SHIPPED); self.settings.write_text(text); self.run_(uu.fix); self.assertEqual(self.settings.read_text(), text)
    def test_broken_file_is_left_alone_and_tried_again(self):
        self.settings.write_text("{ half"); self.assertRaises(ValueError, uu.fix)
        self.assertEqual(self.settings.read_text(), "{ half"); self.put(OLD); self.run_(uu.fix)
        self.assertEqual(json.loads(self.settings.read_text()), SHIPPED)
    def test_link_stays_a_link(self):
        self.put(OLD); real = self.home / "dotfiles.json"; self.settings.rename(real); self.settings.symlink_to(real)
        self.run_(uu.fix); self.assertTrue(self.settings.is_symlink()); self.assertEqual(json.loads(real.read_text()), SHIPPED)

class Notices(Home):
    def setUp(self):
        super().setUp(); self.file = self.home / "notices.json"
        p = mock.patch.object(uu, "NOTICES", self.file); p.start(); self.addCleanup(p.stop)
        self.flag = self.home / "flag"; self.flag.touch()
        self.put([{"id": "n2", "level": "change"}, {"id": "act", "level": "action", "when": [f"path:{self.flag}"]},
                  {"id": "n1", "level": "change"}, {"id": "n0", "level": "news"}, {"id": "other", "level": "news", "when": ["path:/nowhere"]}])
    def put(self, value): self.file.write_text(json.dumps(value))
    def get(self):
        r = json.loads(self.run_(uu.notices)); return [n["id"] for n in r["list"]], r["notify"]
    def test_existing_user(self):
        (self.state / "welcome-shown").touch()
        self.assertEqual(self.get(), (["n2", "act", "n1", "n0"], "act"))
        self.assertEqual(self.get()[1], "act")  # comes back until it is solved
        self.flag.unlink(); self.assertEqual(self.get(), (["n2", "n1", "n0"], "n1"))
        uu.remember("seen", "n1"); self.assertEqual(self.get()[1], "n2"); uu.remember("seen", "n2"); self.assertEqual(self.get()[1], None)
    def test_new_user_only_sees_what_comes_later(self):
        self.assertEqual(self.get(), (["act"], "act")); (self.state / "welcome-shown").touch(); self.flag.unlink()
        self.assertEqual(self.get(), ([], None))
        self.put([{"id": "n3", "level": "change"}] + json.loads(self.file.read_text())); self.assertEqual(self.get(), (["n3"], "n3"))
    def test_new_user_is_recognized_before_the_welcome_window(self):
        self.run_(uu.first_time); (self.state / "welcome-shown").touch(); self.assertEqual(self.get(), (["act"], "act"))
    def test_offer(self):
        (self.state / "welcome-shown").touch(); app = self.home / "app"; offer = {"id": "o", "level": "offer", "app": f"path:{app}"}
        apps = lambda: [(a["id"], a["installed"]) for a in json.loads(self.run_(uu.notices))["apps"]]
        self.put([offer, {"id": "p", "level": "offer", "app": f"path:{app}", "when": ["path:/nowhere"]}])
        self.assertEqual((self.get(), apps()), ((["o"], "o"), [("o", False)]))
        uu.remember("seen", "o"); self.assertEqual(self.get(), (["o"], None))  # one notification, and it stays in the window
        app.touch(); self.assertEqual((self.get(), apps()), (([], None), [("o", True)]))
        app.unlink(); uu.remember("declined", "o"); self.assertEqual((self.get(), apps()), (([], None), [("o", False)]))  # still under Extras
    def test_new_user_gets_no_offer_but_finds_the_app(self):
        self.put([{"id": "o", "level": "offer", "app": "path:/nowhere"}]); self.assertEqual(self.get(), ([], None))
        self.assertEqual(len(json.loads(self.run_(uu.notices))["apps"]), 1)
    def test_not(self): self.assertTrue(uu.holds("!path:/nowhere"))

class Shipped(unittest.TestCase):
    def test_every_notice_is_complete(self):
        words = json.loads((here.parent / "shell/i18n/en.json").read_text()); ids = set()
        for n in json.loads((here.parent / "shell/notices.json").read_text()):
            offer = n["level"] == "offer"
            self.assertLessEqual(n.keys(), {"id", "level", "when"} | ({"app", "name", "icon", "open"} if offer else {"run"})); self.assertIn(n["level"], ("news", "change", "action", "offer"))
            if offer: self.assertTrue(n["name"] and n["icon"]); self.assertIn(n["app"].partition(":")[0], ("package", "flatpak"))
            self.assertNotIn(n["id"], ids); ids.add(n["id"])
            if n["level"] == "action": self.assertTrue(n.get("when"), "an action needs a condition, or it never goes away")
            for test in n.get("when", []): self.assertIn(test.lstrip("!").partition(":")[0], ("package", "flatpak", "path"))
            for part in ("title", "text", *(["button"] if "run" in n else [])): self.assertIn(f"notice_{n['id']}_{part}", words)

unittest.main()
