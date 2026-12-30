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
        self.assertTrue(cli.repo_enabled("duxova-niri-git")); self.assertFalse(cli.repo_enabled("duxova-niri-latest"))
        cli.set_repo("duxova-niri-git", False); self.assertFalse(cli.repo_enabled("duxova-niri-git")); self.assertTrue(cli.repo_enabled("duxova-hyprland"))
    def test_channel_detection(self):
        self.assertEqual(cli.current_channel("niri"), "stable"); cli.set_repo("duxova-niri-latest", True); self.assertEqual(cli.current_channel("niri"), "latest")
        self.assertEqual(cli.current_channel("shell"), "stable"); cli.set_repo("duxova-dms-git", True); self.assertEqual(cli.current_channel("shell"), "git")

class DefaultWm(unittest.TestCase):
    def test_round_trip(self):
        with tempfile.TemporaryDirectory() as d:
            cfg = RealPath(d) / "c"; cfg.write_text('command = "dms-greeter --command niri"\n')
            with mock.patch.object(cli, "GREETD", cfg):
                for wm in cli.WMS:
                    cli.set_default_wm(wm); self.assertEqual(cli.default_wm(), wm)

class Cpu(unittest.TestCase):
    def test_v3(self):
        with tempfile.TemporaryDirectory() as d:
            f = RealPath(d) / "c"
            f.write_text("flags\t\t: sse2 avx2 bmi1 bmi2 fma movbe f16c\n"); self.assertTrue(cli.cpu_v3(f))
            f.write_text("flags\t\t: sse2 ssse3\n"); self.assertFalse(cli.cpu_v3(f))

unittest.main()
