import importlib.machinery, importlib.util, sys, tempfile, unittest
from pathlib import Path
from unittest import mock
sys.dont_write_bytecode = True
here = Path(__file__).parent
loader = importlib.machinery.SourceFileLoader("duxova_cli", str(here / "duxova"))
cli = importlib.util.module_from_spec(importlib.util.spec_from_loader("duxova_cli", loader)); loader.exec_module(cli)
RealPath = Path

class Repos(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(); self.addCleanup(t.cleanup); self.dir = RealPath(t.name)
        for f in (here / "repos").glob("*.repo"): (self.dir / f.name).write_text(f.read_text())
        p = mock.patch.object(cli, "Path", lambda x: self.dir if x == "/etc/yum.repos.d" else RealPath(x)); p.start(); self.addCleanup(p.stop)
    def test_every_channel_names_real_repos(self):
        text = "".join(f.read_text() for f in self.dir.glob("*.repo"))
        for spec in cli.COMPONENTS.values():
            for repos in spec["channels"].values():
                for repo in repos: self.assertIn(f"[{repo}]", text)
    def test_toggle_touches_one_repo(self):
        self.assertFalse(cli.repo_enabled("duxova-niri-git")); cli.set_repo("duxova-niri-git", True)
        self.assertTrue(cli.repo_enabled("duxova-niri-git")); self.assertTrue(cli.repo_enabled("duxova-niri"))
        cli.set_repo("duxova-niri-git", False); self.assertFalse(cli.repo_enabled("duxova-niri-git")); self.assertTrue(cli.repo_enabled("duxova-hyprland"))
    def test_apps_share_one_runtime(self):
        have = {"dux-qt-runtime", "dux-files", "dux-edit", "dux-calendar", "dux-greeter", "dux-music"}
        old, cli.installed = cli.installed, lambda p: p in have; self.addCleanup(setattr, cli, "installed", old)
        def go(component, git):
            remove, add = cli.swaps(cli.COMPONENTS[component], git); have.difference_update(remove); have.update(add); return add
        self.assertEqual(go("files", True), ["dux-files-git", "dux-qt-runtime-git"]); self.assertEqual(cli.current_channel("apps"), "mixed")
        self.assertEqual(go("edit", True), ["dux-edit-git"]); self.assertEqual(go("files", False), ["dux-files"]); self.assertIn("dux-qt-runtime-git", have)
        self.assertEqual(go("edit", False), ["dux-edit", "dux-qt-runtime"]); self.assertEqual(cli.current_channel("apps"), "stable")
        self.assertEqual(go("music", True), ["dux-music-git", "dux-qt-runtime-git"]); go("calendar", True); go("apps", True); self.assertEqual(cli.current_channel("apps"), "git"); go("apps", False); self.assertFalse([p for p in have if p.endswith("-git")])
    def test_channel_detection(self):
        self.assertEqual(cli.current_channel("niri"), "stable"); cli.set_repo("duxova-niri-git", True); self.assertEqual(cli.current_channel("niri"), "git")
        self.assertEqual(cli.current_channel("shell"), "stable"); cli.set_repo("duxova-dms-git", True); self.assertEqual(cli.current_channel("shell"), "git")

class DefaultWm(unittest.TestCase):
    def test_round_trip(self):
        with tempfile.TemporaryDirectory() as d:
            cfg = RealPath(d) / "c"; cfg.write_text('command = "dms-greeter --command niri"\n')
            with mock.patch.object(cli, "GREETD", cfg):
                for wm in cli.WMS:
                    cli.set_default_wm(wm); self.assertEqual(cli.default_wm(), wm)

class Extras(unittest.TestCase):
    def test_crypttab_keeps_the_rest(self):
        text = "# note\nluks-1 UUID=1 none discard\nluks-2 UUID=2\n"
        on = cli.crypttab_with(text, True)
        self.assertEqual(on, "# note\nluks-1 UUID=1 none discard,tpm2-device=auto\nluks-2 UUID=2 none tpm2-device=auto\n")
        self.assertEqual(cli.crypttab_with(on, True), on)
        self.assertEqual(cli.crypttab_with(on, False), "# note\nluks-1 UUID=1 none discard\nluks-2 UUID=2 none\n")
    def test_fcitx_profile(self):
        text = cli.fcitx_profile("us-intl", ["pinyin", "mozc"])
        self.assertIn("[Groups/0/Items/0]\nName=keyboard-us-intl", text); self.assertIn("[Groups/0/Items/2]\nName=mozc", text)

class Cpu(unittest.TestCase):
    def test_v3(self):
        with tempfile.TemporaryDirectory() as d:
            f = RealPath(d) / "c"
            f.write_text("flags\t\t: sse2 avx2 bmi1 bmi2 fma movbe f16c\n"); self.assertTrue(cli.cpu_v3(f))
            f.write_text("flags\t\t: sse2 ssse3\n"); self.assertFalse(cli.cpu_v3(f))

unittest.main()
