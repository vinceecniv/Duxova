"""The notification in a snapshot: its language, and what it says after each outcome. With stand-ins for the programs it runs."""
import os, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = Path(__file__).parent / "duxova-snapshot-notify"


class Notify(unittest.TestCase):
    def run_it(self, locale, status=0, answer="restore"):
        with tempfile.TemporaryDirectory() as folder:
            here = Path(folder)
            (here / "texts").mkdir()
            for language in ("en", "nl"):
                (here / "texts" / language).write_text(f"{language} in %1 now\ntext\nrestore\nrestored\nfailed: %1!\n")
            # The notifications of the shell are there from the second try on.
            for name, body in (("busctl", f"[ -e {here}/up ] || {{ touch {here}/up; exit 1; }}"), ("sleep", f"echo waited >> {here}/waits"), ("duxova-snapshot", "echo 7"), ("pkexec", f"echo first >&2; echo 'no & room' >&2; exit {status}"),
                               ("notify-send", f'shift 4; echo "$*" >> {here}/said; echo {answer}')):
                (here / name).write_text(f"#!/bin/sh\n{body}\n")
                (here / name).chmod(0o755)
            env = {"PATH": f"{here}:{os.environ['PATH']}", "TEXTS": f"{here}/texts", "LANG": locale}
            subprocess.run(["sh", SCRIPT], env=env, check=True)
            self.assertEqual((here / "waits").read_text(), "waited\n")
            return (here / "said").read_text().splitlines()

    def test_language(self):
        self.assertEqual(self.run_it("nl_NL.UTF-8", answer=""), ["-u critical -A restore=restore nl in 7 now text"])
        for other in ("xx_XX", "C.UTF-8", ""):
            self.assertIn("en in 7 now", self.run_it(other, answer="")[0])

    def test_outcomes(self):
        self.assertEqual(self.run_it("en", 0)[1:], ["restore restored"])
        self.assertEqual(self.run_it("en", 126)[1:], [])
        self.assertEqual(self.run_it("en", 1)[1:], ["-u critical restore failed: no & room!"])


if __name__ == "__main__":
    unittest.main()
