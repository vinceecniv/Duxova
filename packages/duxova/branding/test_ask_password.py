"""The questions of systemd as they are in its program, through the sed of our script."""
import re, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = (Path(__file__).parent / "dracut/duxova-ask-password").read_text()


class Questions(unittest.TestCase):
    def test_every_question(self):
        command = re.search(r"sed -i.*?\"\$question\"", SCRIPT, re.S)[0]
        for question, wanted in (("Please enter passphrase for disk Samsung (luks-1):", "WORDS:"), ("Please enter LUKS2 token PIN:", "CODE:"),
                                 ("Please enter TPM2 PIN:", "CODE:"), ("Something else:", "Something else:")):
            with tempfile.NamedTemporaryFile("w+") as file:
                file.write(f"[Ask]\nMessage={question}\nEcho=0\n"); file.flush()
                subprocess.run(["bash", "-c", f"passphrase=WORDS pin=CODE question=$1; {command}", "sh", file.name], check=True)
                self.assertEqual(Path(file.name).read_text(), f"[Ask]\nMessage={wanted}\nEcho=0\n")


if __name__ == "__main__":
    unittest.main()
