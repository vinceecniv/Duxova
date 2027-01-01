import importlib.machinery, importlib.util, unittest
from pathlib import Path
from unittest import mock

loader = importlib.machinery.SourceFileLoader("keyring_unlock", str(Path(__file__).parent / "keyring-unlock"))
ku = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader)); loader.exec_module(ku)


class Keyring(unittest.TestCase):
    def test_automatic_user(self):
        config = '[default_session]\nuser = "greeter"\ncommand = "x"\n'
        self.assertIsNone(ku.automatic_user(config)); self.assertIsNone(ku.automatic_user("not [ toml"))
        self.assertEqual(ku.automatic_user(config + '\n[initial_session]\nuser = "ann"\ncommand = "sh -c \'x\'"\n'), "ann")
    def test_several_answers(self):
        def run(command, **_):
            if command[1] == "search": return mock.Mock(returncode=0 if command[4] == "cryptsetup" else 1, stdout="42\n")
            return mock.Mock(stdout=b"wrong\0right\0")
        with mock.patch.object(ku.subprocess, "run", run):
            self.assertEqual(list(ku.typed()), [b"wrong", b"right"])


if __name__ == "__main__":
    unittest.main()
