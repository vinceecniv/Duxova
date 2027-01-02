import importlib.machinery, importlib.util, contextlib, io, json, sys, tempfile, unittest, unittest.mock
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
    def test_a_file_that_cannot_be_read(self):
        (self.dir / "0.repo").symlink_to("nowhere"); self.assertTrue(cli.repo_enabled("duxova-niri"))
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
    def test_chosen_before_the_installation(self):
        ran = []
        def fails(*_): raise SystemExit(1)
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cli, "EXTRAS_FILE", RealPath(d) / "e"), mock.patch.object(cli, "need_root"), mock.patch.object(cli, "tell_extras") as tell, \
                mock.patch.object(cli, "cmd_gaming", lambda a: ran.append("gaming")), mock.patch.object(cli, "cmd_input", lambda a: ran.append(a.language)), mock.patch.object(cli, "add_backup", fails), \
                mock.patch.object(cli.signal, "signal"), mock.patch.dict(cli.os.environ), mock.patch.object(cli.subprocess, "run", return_value=mock.Mock(stdout="full\n")) as net, contextlib.redirect_stderr(io.StringIO()):
            self.addCleanup(cli.LATER.update, running=False)
            cli.EXTRAS_FILE.write_text('{"user": "jane", "extras": ["backup", "gaming", "input-zh", "input-ja", "rocket"]}')
            net.return_value.stdout = "none\n"
            with contextlib.redirect_stdout(io.StringIO()): cli.cmd_extras(None)
            self.assertEqual(ran, []); net.return_value.stdout = "full\n"
            cli.cmd_extras(None); self.assertEqual(ran, ["gaming", ["zh", "ja"]]); self.assertEqual(cli.extras_waiting(), ("jane", ["backup"], 1))
            tell.assert_called_once_with("jane", ["gaming", "input-zh", "input-ja"])
            for _ in range(cli.EXTRAS_TRIES): cli.cmd_extras(None)
            self.assertFalse(cli.EXTRAS_FILE.exists()); self.assertEqual(len(ran), 2)
    def test_printers(self):
        ran, answers, default, bus = [], {}, [""], ["bus"]
        def cups(*c):
            ran.append(c)
            if c[:2] == ("lpstat", "-v"): return mock.Mock(returncode=0, stdout="device for Mine: usb://x\n", stderr="")
            if c[:2] == ("lpstat", "-d"): return mock.Mock(returncode=0, stdout=default[0])
            if c[1] == "-d": default[0] = f"system default destination: {c[2]}\n"; return mock.Mock(returncode=0)
            said = answers.get(c[c.index("-v") + 1], ""); return mock.Mock(returncode=bool(said), stderr=said)
        one = lambda name, uri, **more: {"name": name, "uri": uri, **more}
        HP = one("HP LaserJet (6B)", "dnssd://HP%20LaserJet%20(6B)._ipps._tcp.local/", default=True)
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cli, "PRINTERS_FILE", RealPath(d) / "p"), mock.patch.object(cli, "cups", cups), mock.patch.object(cli, "session_bus", lambda u: bus[0]), \
                mock.patch.object(cli, "notice_texts", lambda: list("abcde")), mock.patch.object(cli, "notify") as tell, contextlib.redirect_stderr(io.StringIO()):
            write = lambda *p, turns=0: cli.PRINTERS_FILE.write_text(json.dumps({"user": "jane", "printers": p, "turns": turns}))
            added = lambda: [c[2] for c in ran if c[:2] == ("lpadmin", "-p")]
            answers |= {"ipp://old/": "lpadmin: Unable to create PPD: Printer does not support required IPP attributes or document formats.", "ipp://off/": "lpadmin: Unable to connect to off:631: Host is down"}
            bus[0] = None; write(HP); cli.add_printers(); self.assertEqual(ran, []); bus[0] = "bus"  # nobody is logged in
            write(HP, one("Old", "ipp://old/"), one("Off", "ipp://off/"), one("Mine", "ipp://mine/")); cli.add_printers()
            self.assertEqual(added(), ["HP_LaserJet_6B", "Old", "Off"]); self.assertIn("HP_LaserJet_6B", default[0])
            self.assertEqual([c.args for c in tell.call_args_list], [("jane", "c", "HP LaserJet (6B)"), ("jane", "d", "Old\ne")])
            self.assertEqual(json.loads(cli.PRINTERS_FILE.read_text()), {"user": "jane", "printers": [one("Off", "ipp://off/")], "turns": 1})
            ran.clear(); write(one("Off", "ipp://off/"), turns=30); cli.add_printers(); self.assertEqual(ran, [])  # not every two minutes for ever
            answers.pop("ipp://off/"); write(one("Off", "ipp://off/", default=True), turns=29); cli.add_printers(); self.assertEqual(added(), ["Off"])
            self.assertFalse(cli.PRINTERS_FILE.exists()); self.assertIn("HP", default[0])  # the default that was chosen stays
            # An old encryption: the same printer without it.
            tell.reset_mock(); answers[HP["uri"]] = "lpadmin: TLS"; write(HP); cli.add_printers(); self.assertEqual(ran[-2][6], "dnssd://HP%20LaserJet%20(6B)._ipp._tcp.local/"); tell.assert_called_once()
            tell.reset_mock(); answers["ipp://off/"] = "no"; write(one("Off", "ipp://off/"), turns=10004); cli.add_printers(); self.assertFalse(cli.PRINTERS_FILE.exists()); tell.assert_called_once_with("jane", "d", "Off\ne")
            cli.PRINTERS_FILE.write_text("broken"); cli.add_printers(); self.assertFalse(cli.PRINTERS_FILE.exists())
    def test_crypttab_keeps_the_rest(self):
        text = "# note\nluks-1 UUID=1 none discard\nluks-2 UUID=2\n"
        on = cli.crypttab_with(text, True)
        self.assertEqual(on, "# note\nluks-1 UUID=1 none discard,tpm2-device=auto\nluks-2 UUID=2 none tpm2-device=auto\n")
        self.assertEqual(cli.crypttab_with(on, True), on)
        self.assertEqual(cli.crypttab_with(on, False), "# note\nluks-1 UUID=1 none discard\nluks-2 UUID=2 none\n")
    def test_tpm_mode(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cli, "TPM_DRACUT", RealPath(d) / "c"):
            self.assertEqual(cli.tpm_mode(), "")
            for text, mode in (('add_dracutmodules+=" tpm2-tss "\n', "auto"), ('# auto\nx\n', "auto"), ('# pin\nx\n', "pin")):
                cli.TPM_DRACUT.write_text(text); self.assertEqual(cli.tpm_mode(), mode)
    def test_firmware_that_measures_nothing(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cli, "TPM_PCR", RealPath(d) / "7"):
            self.assertFalse(cli.tpm_measures())
            cli.TPM_PCR.write_text("0" * 64 + "\n"); self.assertFalse(cli.tpm_measures())
            cli.TPM_PCR.write_text("0" * 63 + "A\n"); self.assertTrue(cli.tpm_measures())
    def test_auto_login(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(cli, "GREETD", RealPath(d) / "c"):
            self.assertFalse(cli.auto_login())
            cli.GREETD.write_text('[default_session]\nuser = "greeter"\n'); self.assertFalse(cli.auto_login())
            cli.GREETD.write_text('[initial_session]\nuser = "ann"\n'); self.assertTrue(cli.auto_login())
    def test_fcitx_profile(self):
        text = cli.fcitx_profile("us-intl", ["pinyin", "mozc"])
        self.assertIn("[Groups/0/Items/0]\nName=keyboard-us-intl", text); self.assertIn("[Groups/0/Items/2]\nName=mozc", text)

    def test_tailscale(self):
        for action, user, want in (("on", "ann", [["systemctl", "enable", "--now", "tailscaled.service"], ["tailscale", "set", "--operator=ann"]]),
                                   ("on", None, [["systemctl", "enable", "--now", "tailscaled.service"]]),
                                   ("off", "ann", [["systemctl", "disable", "--now", "tailscaled.service"]])):
            runs = []
            with mock.patch.multiple(cli, need_root=lambda: None, installed=lambda _p: True, calling_user=lambda: user and mock.Mock(pw_name=user)), \
                    mock.patch.object(cli.subprocess, "run", lambda c, **_k: runs.append(c)), contextlib.redirect_stdout(io.StringIO()):
                cli.cmd_tailscale(mock.Mock(action=action, yes=True))
            self.assertEqual(runs, want)


class App(unittest.TestCase):
    def go(self, name):
        with tempfile.TemporaryDirectory() as d:
            file = RealPath(d) / "n"; file.write_text(json.dumps([{"id": "a", "level": "offer", "app": "package:dux-a"}, {"id": "n", "level": "news"}])); ran = []
            with mock.patch.object(cli, "NOTICES", file), mock.patch.object(cli, "need_root", lambda: None), mock.patch.object(cli, "dnf", lambda *a, yes: ran.append((a, yes))), contextlib.redirect_stderr(io.StringIO()):
                cli.cmd_app(cli.argparse.Namespace(name=name, yes=True))
            return ran
    def test_installs_what_is_offered(self): self.assertEqual(self.go("a"), [(("install", "dux-a"), True)])
    def test_nothing_else(self):
        for name in ("n", "dux-a", "bash"): self.assertRaises(SystemExit, self.go, name)

class Cpu(unittest.TestCase):
    def test_v3(self):
        with tempfile.TemporaryDirectory() as d:
            f = RealPath(d) / "c"
            f.write_text("flags\t\t: sse2 avx2 bmi1 bmi2 fma movbe f16c\n"); self.assertTrue(cli.cpu_v3(f))
            f.write_text("flags\t\t: sse2 ssse3\n"); self.assertFalse(cli.cpu_v3(f))

class Preselect(unittest.TestCase):
    def test_only_the_caller_changes(self):
        with cli.tempfile.TemporaryDirectory() as directory:
            old, cli.GREETER_MEMORY = cli.GREETER_MEMORY, cli.Path(directory) / "memory.json"; self.addCleanup(setattr, cli, "GREETER_MEMORY", old)
            eva = {"sessionId": "/usr/share/wayland-sessions/niri.desktop", "desktopId": "niri.desktop"}
            cli.GREETER_MEMORY.write_text(cli.json.dumps({"lastSuccessfulUser": "eva", "userSessions": {"eva": eva, "jan": eva}}))
            cli.preselect("labwc", "jan")
            memory = cli.json.loads(cli.GREETER_MEMORY.read_text())
            self.assertEqual((memory["lastSuccessfulUser"], memory["userSessions"]["eva"]), ("eva", eva))
            self.assertEqual(memory["userSessions"]["jan"]["desktopId"], "labwc.desktop")
            cli.GREETER_MEMORY.write_text("broken"); cli.preselect("niri", None)
            self.assertEqual(cli.json.loads(cli.GREETER_MEMORY.read_text())["lastSessionDesktopId"], "niri.desktop")

class Report(unittest.TestCase):
    def clean(self, text): return cli.anonymous(text, "jan", "Jan de Vries", "laptop-jan.lan", "/home/jan")
    def test_personal_data_goes(self):
        for text in ("open /home/jan/Documents/Belasting 2026.pdf", "user jan logged in", "Vries", "host laptop-jan up", "laptop-jan.lan", "mail j.x@example.org now", "user_jan_x",
                     "wlan0: SSID='Cafe Thuis' lost", "ssid=ThuisNet", "aa:bb:cc:dd:ee:ff", "from 192.168.1.23 port 22", "fe80::1c2d:3e4f:aabb:ccdd", "2001:db8:85a3::8a2e:370:7334",
                     "2001:db8:1:2:3:4:5:7334", "luks-1b4e28ba-2fa1-11d2-883f-0016d3cca427", "0123456789abcdef0123456789abcdef", "SerialNumber: S4EWNX0", "https://jan:geheim@example.org/a?token=abc",
                     "/run/media/jan/USB VAN JAN/x", "GET https://api.example.org/v1/private?q=1"):
            with self.subTest(text=text):
                new = self.clean(text).lower()
                for secret in ("Documents", "Belasting", "jan", "vries", "laptop", "j.x@", "Cafe", "Thuis", "aa:bb", "192.168", "fe80", "aabb", "db8", "7334", "1b4e28ba", "0123456789",
                               "S4EWNX0", "geheim", "token", "USB VAN", "private"):
                    self.assertNotIn(secret.lower(), new)
    def test_what_helps_stays(self):
        for text in ("/usr/lib64/libfoo.so.1.2.3", "niri 26.12-1.fc45", "Linux 7.3.11-300.fc45.x86_64", "17:01:22 failed", "user@1000.service failed", "januari", "pci 0000:00:02.0: error -110",
                     "/home/janet", "std::vector"):
            self.assertEqual(self.clean(text), text)
        self.assertEqual(self.clean("/home/jan/.config/niri/config.kdl:12"), "~/.config/niri/config.kdl:12")
    def test_only_the_system_and_the_desktop(self):
        entry = lambda who, uid, **more: cli.json.dumps({"SYSLOG_IDENTIFIER": who, "_UID": str(uid), "MESSAGE": who + " failed", **more})
        journal = "\n".join([entry("kernel", 0), entry("niri", 1000), entry("brave", 1000), entry("sudo", 0), entry("box", 0, CONTAINER_ID="x"), entry("bytes", 0, MESSAGE=[1, 2])])
        self.assertEqual(cli.system_errors(journal), "kernel: kernel failed\nniri: niri failed")
    def test_each_message_once(self): self.assertEqual(cli.last_lines("a 1\nb\na 2\n", 5), "b\na 2  (x2)")

class Count(unittest.TestCase):
    def test_once(self):
        sent, answer = [], [None]
        def urlopen(request, timeout):
            sent.append((request.full_url, json.loads(request.data)))
            if answer[0]: raise answer[0]
            return unittest.mock.Mock()
        with tempfile.TemporaryDirectory() as t, unittest.mock.patch.multiple(cli, COUNT_URL="", COUNT_FILE=Path(t, "count"), OS_RELEASE=Path(t, "os")), unittest.mock.patch.object(cli.urllib.request, "urlopen", urlopen):
            Path(t, "os").write_text("VERSION_ID=45\n"); file = Path(t, "count")
            file.touch(); cli.count_start(); self.assertEqual((sent, file.exists()), ([], False))  # nothing counts yet
            cli.COUNT_URL = "https://a/"; error = lambda code: cli.urllib.error.HTTPError("", code, "", {}, None)
            for answer[0], stays in ((cli.urllib.error.URLError("no internet"), True), (error(503), True), (error(400), False), (None, False)):
                file.touch(); cli.count_start(); self.assertEqual(file.exists(), stays)
            self.assertEqual(sent[-1], ("https://a/", {"what": "started", "version": "45"})); sent.clear()
            file.touch(); cli.os.utime(file, (0, 0)); cli.count_start(); self.assertEqual((sent, file.exists()), ([], False))


class Certificate(unittest.TestCase):
    def test_address(self):
        with tempfile.TemporaryDirectory() as t, unittest.mock.patch.multiple(cli, CERTIFICATE="", CAME_FROM=Path(t, "from"), MACHINE_ID=Path(t, "id"), OS_RELEASE=Path(t, "os")), \
                unittest.mock.patch.object(cli.pwd, "getpwuid", lambda _: unittest.mock.Mock(pw_gecos="Zoë & Co,,,", pw_name="zoe")), unittest.mock.patch.dict(cli.os.environ, {"LANG": "nl_NL.UTF-8"}, clear=True):
            self.assertEqual(cli.certificate(), ""); cli.CERTIFICATE = "https://a/"
            self.assertEqual(cli.certificate(), "https://a/?name=Zo%C3%AB%20%26%20Co&lang=nl&new=1")
            Path(t, "from").write_text("windows\n"); Path(t, "os").write_text('ID=duxova\nVERSION_ID="45"\n'); Path(t, "id").write_text("x"); cli.os.utime(Path(t, "id"), (1798900000, 1798900000))
            self.assertRegex(cli.certificate(), r"&from=windows&to=45&date=2027-01-0\d&lang=nl&new=1$")


class NoPassphrase(unittest.TestCase):
    def test_crypttab(self):
        empty = cli.crypttab_with(cli.crypttab_with("duxova UUID=1 none discard,tpm2-device=auto\n", False), True, cli.EMPTY_OPTION)
        self.assertEqual(empty, "duxova UUID=1 none discard,try-empty-password=yes\n")
        self.assertEqual(cli.crypttab_with(empty, False, cli.EMPTY_OPTION), "duxova UUID=1 none discard\n")
    def test_keys_go_by_file(self):
        def same(one, two): return ["sh", "-c", 'test "$(cat "$1")" = secret && test ! -s "$2"', "sh", one, two]
        self.assertTrue(cli.with_keys(same, "secret", ""))
        self.assertFalse(cli.with_keys(same, "other", ""))

class SecurityChip(unittest.TestCase):
    def test_only_version_2(self):
        with tempfile.NamedTemporaryFile("w+") as file, mock.patch.object(cli, "TPM_VERSION", Path(file.name)):
            self.assertFalse(cli.has_tpm())
            for version, wanted in (("1", False), ("2", True)):
                Path(file.name).write_text(version + "\n"); self.assertEqual(cli.has_tpm(), wanted)

unittest.main()
