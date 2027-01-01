import importlib.machinery, importlib.util, os, sys, tempfile, unittest
from unittest import mock
from pathlib import Path
sys.dont_write_bytecode = True
os.environ["TZ"] = "UTC"
loader = importlib.machinery.SourceFileLoader("snap", str(Path(__file__).parent / "duxova-snapshot"))
snap = importlib.util.module_from_spec(importlib.util.spec_from_loader("snap", loader)); loader.exec_module(snap)

OPTS = "root=UUID=ab ro rootflags=subvol=root,compress=zstd:1 rd.luks.uuid=cd quiet splash"

class Base(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory(); self.addCleanup(self.dir.cleanup)
        base = Path(self.dir.name); self.root = base / "root"
        snap.BOOT, snap.SNAPSHOTS = base / "boot", base / "snaps"
        (snap.BOOT / "loader/entries").mkdir(parents=True); snap.SNAPSHOTS.mkdir()
    def kernel(self, version, boot=True):
        (snap.BOOT / f"loader/entries/m-{version}.conf").write_text(
            f"title Duxova\nversion {version}\nlinux /vmlinuz-{version}\ninitrd /initramfs-{version}.img $tuned_initrd\noptions {OPTS}\n")
        if boot: (snap.BOOT / f"vmlinuz-{version}").touch()
    def modules(self, root, *versions):
        for v in versions:
            d = Path(root) / "usr/lib/modules" / v; d.mkdir(parents=True); (d / "modules.dep").touch()
    def snapshot(self, n, *versions, description="dnf upgrade"):
        d = snap.SNAPSHOTS / str(n); (d / "snapshot").mkdir(parents=True)
        (d / "info.xml").write_text(f"<snapshot><type>pre</type><num>{n}</num><date>2026-12-30 10:00:0{n}</date><description>{description}</description></snapshot>")
        self.modules(d / "snapshot", *versions)
    def menu(self): return snap.render_menu(snap.snapshots(), snap.boot_entries(snap.BOOT / "loader/entries"))
    def active(self): return {e["version"] for e in snap.boot_entries(snap.BOOT / "loader/entries")}

class Menu(Base):
    def test_newest_shared_kernel_and_options(self):
        self.kernel("7.3.9-300"); self.kernel("7.3.11-300"); self.snapshot(1, "7.3.9-300", "7.3.8-300"); self.snapshot(2, "7.3.9-300", "7.3.11-300")
        menu = self.menu(); first, second = menu.split("menuentry")[1:]
        self.assertIn("vmlinuz-7.3.11-300", first); self.assertIn("vmlinuz-7.3.9-300", second)
        self.assertIn("rootflags=subvol=snapshots/2/snapshot ro rd.overlay=1 systemd.mask=systemd-remount-fs.service duxova.snapshot=2", first)
        self.assertNotIn("subvol=root", menu); self.assertIn("rd.luks.uuid=cd", menu); self.assertNotIn("tuned_initrd", menu)
    def test_snapshot_without_kernel_is_hidden(self):
        self.kernel("7.3.11-300"); self.snapshot(1, "7.0.1-300"); self.assertIn("No bootable", self.menu())
    def test_description_cannot_break_out(self):
        self.kernel("7.3.11-300"); self.snapshot(1, "7.3.11-300", description="x' { reboot } $(id)")
        line = self.menu().splitlines()[0]; self.assertEqual(line.count("'"), 2)
    def test_limit(self):
        self.kernel("7.3.11-300")
        for n in range(1, 6): self.snapshot(n, "7.3.11-300")
        self.assertEqual(snap.render_menu(snap.snapshots(), snap.boot_entries(snap.BOOT / "loader/entries"), 3).count("menuentry"), 3)

    def test_an_update_is_one_choice(self):
        found = [{"number": 3, "type": "post", "pre": 2}, {"number": 2, "type": "pre", "pre": 0}, {"number": 1, "type": "post", "pre": 9}]
        self.assertEqual([s["number"] for s in snap.choices(found)], [2, 1])
        title = snap.menu_title({"date": "2026-12-30 10:00:00", "type": "pre", "description": "dnf -y upgrade --refresh"})
        self.assertEqual(title, "30-12-2026 10:00  Before: dnf upgrade")

class Space(unittest.TestCase):
    def test_reads_both_tools(self):
        self.assertEqual(snap.measure("Type Perc\nTOTAL       57%     3029458406   5306944950\nnone 100% 17", "")[0], 3029458406)
        self.assertEqual(snap.measure("", "     Total   Exclusive  Set shared  Filename\n5253677056    17207296  3005239296  /.snapshots/12/snapshot\n")[1], {12: 17207296})

    def test_measures_only_when_needed(self):
        runs = []; found = [{"number": 1, "date": "a", "path": "/1"}]
        def measured(paths): runs.append(paths); return {"used": len(runs), "free": 1, "own": {1: 5}}
        with tempfile.TemporaryDirectory() as cache, mock.patch.multiple(snap, CACHE=Path(cache), snapshots=lambda: found, measure_space=measured):
            used = lambda: [r["used"] for r in snap.space()]
            self.assertEqual([used(), used()], [[1], [1]])
            found.append({"number": 2, "date": "b", "path": "/2"})
            self.assertEqual([used(), used()], [[1, 2], [2]])
            with mock.patch.object(snap, "SPACE_AGE", 0): self.assertEqual(used(), [2, 3])
            (Path(cache) / "space.json").write_text("{broken")
            self.assertEqual(used(), [4])

class Changes(unittest.TestCase):
    def test_compare(self):
        old = {"a": {("1", "1")}, "b": {("1", "1")}, "gone": {("1", "1")}, "kernel": {("7.3.9", "3"), ("7.3.10", "3")}, "same": {("1", "1")}}
        new = {"a": {("2", "1")}, "b": {("1", "2")}, "new": {("1", "1")}, "kernel": {("7.3.10", "3"), ("7.3.11", "3")}, "same": {("1", "1")}}
        self.assertEqual(snap.compare(old, new), {"updated": [["a", "1", "2"], ["b", "1-1", "1-2"], ["kernel", "7.3.9, 7.3.10", "7.3.10, 7.3.11"]], "added": ["new"], "removed": ["gone"]})
    def test_keep_goes_back_to_the_old_cleanup(self):
        calls = []; old, snap.modify = snap.modify, lambda *a: calls.append(a); self.addCleanup(setattr, snap, "modify", old)
        snap.keep({"number": 3, "cleanup": "timeline", "userdata": {}}, True); snap.keep({"number": 3, "cleanup": "", "userdata": {"duxova-cleanup": "timeline"}}, False)
        snap.keep({"number": 1, "cleanup": "", "userdata": {}}, True); snap.keep({"number": 1, "cleanup": "", "userdata": {}}, False)
        self.assertEqual(calls, [(3, "-c", "", "-u", "duxova-cleanup=timeline"), (3, "-c", "timeline"), (1, "-c", "number")])

class Reconcile(Base):
    def test_parks_and_restores(self):
        self.kernel("7.3.9-300"); self.kernel("7.3.11-300"); self.modules(self.root, "7.3.9-300")
        snap.reconcile_entries(self.root); self.assertEqual(self.active(), {"7.3.9-300"})
        self.modules(self.root, "7.3.11-300"); snap.reconcile_entries(self.root); self.assertEqual(self.active(), {"7.3.9-300", "7.3.11-300"})
    def test_never_empties_the_menu(self):
        self.kernel("7.3.11-300"); self.modules(self.root, "7.0.1-300")
        snap.reconcile_entries(self.root); self.assertEqual(self.active(), {"7.3.11-300"})

class Versions(unittest.TestCase):
    def test_numeric(self): self.assertGreater(snap.version_key("7.3.11-300.fc45"), snap.version_key("7.3.9-300.fc45"))

unittest.main()
