import hashlib, os, subprocess, tempfile, unittest
from pathlib import Path


class Due(unittest.TestCase):
    def due(self, theme="adw-gtk3-dark", css='@import url("dank-colors.css");\n', colors=True, copy=None):
        with tempfile.TemporaryDirectory() as home:
            home = Path(home)
            for folder in ("bin", ".config/gtk-3.0", "sys/adw-gtk3/gtk-3.0"): (home / folder).mkdir(parents=True)
            (home / "bin/gsettings").write_text(f"#!/bin/sh\necho \"'{theme}'\"\n"); (home / "bin/gsettings").chmod(0o755)
            (home / "sys/adw-gtk3/gtk-3.0/gtk.css").write_text("new")
            if css is not None: (home / ".config/gtk-3.0/gtk.css").write_text(css)
            if colors: (home / ".config/gtk-3.0/dank-colors.css").write_text("")
            if copy is not None:
                (home / ".local/share/themes/adw-gtk3").mkdir(parents=True)
                if copy: (home / ".local/share/themes/adw-gtk3/.dms-copy").write_text(copy)
            return subprocess.run([Path(__file__).parent / "gtk3-theme-due"], check=False, env={
                "HOME": str(home), "PATH": f"{home}/bin:{os.environ['PATH']}", "DUXOVA_THEMES": str(home / "sys")}).returncode == 0

    def test_due(self):
        current = f"src=/x\nsha256={hashlib.sha256(b'new').hexdigest()}\n"
        self.assertTrue(self.due())
        self.assertTrue(self.due(css="", copy="src=/x\nsha256=old\n"))
        self.assertFalse(self.due(css="", copy=current))
        self.assertFalse(self.due(copy=""))  # a copy of the user
        self.assertFalse(self.due(theme="Breeze"))
        self.assertFalse(self.due(css="* { color: red; }"))
        self.assertFalse(self.due(css=None))
        self.assertFalse(self.due(colors=False))


if __name__ == "__main__":
    unittest.main()
