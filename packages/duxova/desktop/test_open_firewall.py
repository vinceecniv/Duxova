import os, subprocess, tempfile, unittest
from pathlib import Path

# One file per port that is open, in "always" (--permanent) and "now".
FAKE = """#!/usr/bin/bash
where=now
for a; do case $a in
  --state) [ ! -e "$DUXOVA_ROOT/off" ]; exit;;
  --get-default-zone) echo public; exit;;
  --permanent) where=always;;
  --query-port=*) port=${a#*=}; [ -e "$DUXOVA_ROOT/$where-${port/\\//-}" ]; exit;;
  --add-port=*) port=${a#*=}; touch "$DUXOVA_ROOT/$where-${port/\\//-}";;
  --remove-port=*) port=${a#*=}; rm -f "$DUXOVA_ROOT/$where-${port/\\//-}";;
esac; done
"""
ALL = ["always-53317-tcp", "always-53317-udp", "now-53317-tcp", "now-53317-udp"]


class OpenFirewall(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        (self.root / "bin").mkdir()
        fake = self.root / "bin/firewall-cmd"
        fake.write_text(FAKE)
        fake.chmod(0o755)
        self.app = self.root / "var/lib/flatpak/app/org.localsend.localsend_app"

    def open(self):
        subprocess.run([Path(__file__).with_name("open-firewall")], check=True,
                       env={"DUXOVA_ROOT": str(self.root), "PATH": f"{self.root}/bin:{os.environ['PATH']}"})
        return sorted(p.name for p in self.root.glob("*-53317-*"))

    def test_opens_and_closes_with_the_app(self):
        self.assertEqual(self.open(), [])
        self.app.mkdir(parents=True)
        self.assertEqual(self.open(), ALL)
        self.app.rmdir()
        self.assertEqual(self.open(), [])
        self.app.mkdir()
        self.assertEqual(self.open(), ALL)

    def test_stays_closed_for_who_closed_it(self):
        self.app.mkdir(parents=True)
        for name in self.open():
            (self.root / name).unlink()
        self.assertEqual(self.open(), [])

    def test_leaves_what_was_open_already(self):
        for name in ALL:
            (self.root / name).touch()
        self.app.mkdir(parents=True)
        self.open()
        self.app.rmdir()
        self.assertEqual(self.open(), ALL)

    def test_waits_for_a_firewall_that_is_off(self):
        (self.root / "off").touch()
        self.app.mkdir(parents=True)
        self.assertEqual(self.open(), [])
        (self.root / "off").unlink()
        self.assertEqual(self.open(), ALL)


unittest.main()
