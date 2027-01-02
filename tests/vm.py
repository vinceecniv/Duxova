#!/usr/bin/python3
"""Drive a QEMU VM for the boot and install tests. Runs in the builder container.

vm.py start --name N [--iso F] [--usb F] [--disk F] [--disk2 F] [--mem MB] [--tpm] [--size 1920x1080]   start in the background
vm.py shot  --name N FILE.png                          screenshot
vm.py key   --name N KEY [KEY ...]                     press keys (ret, spc, meta_l-e, ...)
vm.py type  --name N TEXT                              type text
vm.py quit  --name N
"""
import argparse, json, os, shutil, socket, subprocess, sys, time
from pathlib import Path

RUN = Path("/vm")
KEYS = {" ": "spc", "\n": "ret", "-": "minus", "=": "equal", "/": "slash", ".": "dot", ",": "comma", ";": "semicolon",
        "'": "apostrophe", "\\": "backslash", "[": "bracket_left", "]": "bracket_right", "`": "grave_accent"}
SHIFT = {"_": "minus", "+": "equal", "?": "slash", ">": "dot", "<": "comma", ":": "semicolon", '"': "apostrophe", "|": "backslash",
         "{": "bracket_left", "}": "bracket_right", "~": "grave_accent", **{c: str((i + 1) % 10) for i, c in enumerate("!@#$%^&*()")}}


def qmp(name, *commands):
    s = socket.socket(socket.AF_UNIX); s.connect(str(RUN / f"{name}.qmp")); f = s.makefile("rw")
    f.readline()
    for c in ({"execute": "qmp_capabilities"}, *commands):
        f.write(json.dumps(c) + "\n"); f.flush()
        while True:
            reply = json.loads(f.readline())
            if "error" in reply: sys.exit(str(reply["error"]))
            if "return" in reply: break


def press(name, combo):
    keys = [{"type": "qcode", "data": k} for k in combo.split("-")] if combo not in ("minus",) else [{"type": "qcode", "data": "minus"}]
    qmp(name, {"execute": "send-key", "arguments": {"keys": keys, "hold-time": 40}}); time.sleep(0.06)


p = argparse.ArgumentParser(); p.add_argument("action"); p.add_argument("--name", default="vm"); p.add_argument("--iso"); p.add_argument("--usb"); p.add_argument("--port", action="store_true", help="a USB port, for the action plug FILE"); p.add_argument("--disk"); p.add_argument("--disk2")
p.add_argument("--window", action="store_true"); p.add_argument("--no-gl", action="store_true"); p.add_argument("--tpm", action="store_true"); p.add_argument("--mem", default="4096"); p.add_argument("--second", action="store_true", help="a second screen"); p.add_argument("--size", default="1280x800"); p.add_argument("args", nargs="*"); a = p.parse_args()
if a.action == "start":
    size = a.size.split("x"); vars_ = RUN / f"{a.name}.vars"
    # The 2 MB firmware leaves the TPM alone: all PCRs stay zero, and a key bound to them is bound to nothing.
    firmware, kind = (("_4M.secboot.qcow2", "qcow2") if a.tpm else (".fd", "raw"))
    if not vars_.exists(): shutil.copy(f"/usr/share/edk2/ovmf/OVMF_VARS{firmware}", vars_)
    cmd = ["qemu-system-x86_64", "-enable-kvm", "-machine", "q35", "-cpu", "host", "-smp", "4", "-m", a.mem,
           "-drive", f"if=pflash,format={kind},readonly=on,file=/usr/share/edk2/ovmf/OVMF_CODE{firmware}", "-drive", f"if=pflash,format={kind},file={vars_}",
           *(["-device", f"virtio-vga-gl,xres={size[0]},yres={size[1]}", "-display", "gtk,gl=on,show-menubar=off,window-close=on"] if a.window else
             ["-device", f"virtio-vga,xres={size[0]},yres={size[1]}", "-display", "none"] if a.no_gl or not Path("/dev/dri/renderD128").exists() else
             ["-device", f"virtio-vga-gl,xres={size[0]},yres={size[1]}", "-display", "egl-headless,rendernode=/dev/dri/renderD128"]), "-device", "virtio-keyboard-pci", "-device", "virtio-tablet-pci",
           "-netdev", "user,id=n", "-device", "virtio-net-pci,netdev=n", "-device", "virtio-rng-pci",
           "-serial", f"file:{RUN}/{a.name}.serial", "-qmp", f"unix:{RUN}/{a.name}.qmp,server,nowait",
           "-device", "virtio-serial-pci", "-chardev", f"socket,path={RUN}/{a.name}.ga,server=on,wait=off,id=ga", "-device", "virtserialport,chardev=ga,name=org.qemu.guest_agent.0"]
    if a.tpm:  # a TPM 2.0 chip and Secure Boot with Microsoft's keys
        state = RUN / f"{a.name}.tpm"; state.mkdir(exist_ok=True)
        subprocess.run(["swtpm", "socket", "--tpm2", "--tpmstate", f"dir={state}", "--ctrl", f"type=unixio,path={state}/sock", "--daemon", "--terminate"], check=True)
        cmd[cmd.index("q35")] = "q35,smm=on"
        cmd += ["-global", "driver=cfi.pflash01,property=secure,value=on", "-chardev", f"socket,id=tpm,path={state}/sock", "-tpmdev", "emulator,id=tpm0,chardev=tpm", "-device", "tpm-crb,tpmdev=tpm0"]
    if a.second: cmd += ["-device", "virtio-gpu-pci,xres=1920,yres=1080"]
    for disk in filter(None, (a.disk, a.disk2)): cmd += ["-drive", f"file={disk},if=virtio,format=qcow2,discard=unmap"]
    if a.iso: cmd += ["-drive", f"file={a.iso},media=cdrom,readonly=on,format=raw"]
    if a.usb: cmd += ["-drive", f"file={a.usb},if=none,id=stick,format=raw", "-device", "qemu-xhci", "-device", "usb-storage,drive=stick,removable=on,bootindex=1"]
    if a.port and not a.usb: cmd += ["-device", "qemu-xhci"]
    subprocess.Popen(cmd, stdout=open(RUN / f"{a.name}.log", "w"), stderr=subprocess.STDOUT, start_new_session=True)
elif a.action == "plug":
    qmp(a.name, {"execute": "blockdev-add", "arguments": {"driver": "raw", "node-name": "stick", "file": {"driver": "file", "filename": a.args[0]}}})
    qmp(a.name, {"execute": "device_add", "arguments": {"driver": "usb-storage", "id": "stick", "drive": "stick", "removable": True}})
elif a.action == "shot":
    qmp(a.name, {"execute": "screendump", "arguments": {"filename": a.args[0], "format": "png"}})
elif a.action == "key":
    for k in a.args: press(a.name, k)
elif a.action in ("click", "move", "scroll"):  # x y (and the number of steps down) as if the screen is 1280x800
    x, y = (round(int(v) * 32767 / size) for v, size in zip(a.args, (1280, 800)))
    send = lambda *e: qmp(a.name, {"execute": "input-send-event", "arguments": {"events": list(e)}})
    send(*({"type": "abs", "data": {"axis": axis, "value": v}} for axis, v in (("x", x), ("y", y)))); time.sleep(.2)
    for down in (True, False) if a.action == "click" else ():
        send({"type": "btn", "data": {"button": "left", "down": down}}); time.sleep(.1)
    for down in (True, False) * int(a.args[2]) if a.action == "scroll" else ():
        send({"type": "btn", "data": {"button": "wheel-down", "down": down}}); time.sleep(.02)
elif a.action == "type":
    for c in " ".join(a.args):
        press(a.name, KEYS.get(c) or (f"shift-{SHIFT[c]}" if c in SHIFT else f"shift-{c.lower()}" if c.isupper() else c))
elif a.action == "quit":
    qmp(a.name, {"execute": "quit"})
elif a.action == "exec":  # through the guest agent
    s = socket.socket(socket.AF_UNIX); s.settimeout(20); s.connect(str(RUN / f"{a.name}.ga")); f = s.makefile("rw")
    def call(cmd, **kw):
        f.write(json.dumps({"execute": cmd, "arguments": kw}) + "\n"); f.flush(); return json.loads(f.readline())
    import base64, random
    # Drop a late answer to an earlier client that gave up.
    token = random.randrange(1 << 30); f.write(json.dumps({"execute": "guest-sync", "arguments": {"id": token}}) + "\n"); f.flush()
    while json.loads(f.readline()).get("return") != token: pass
    pid = call("guest-exec", path="/usr/bin/bash", arg=["-c", " ".join(a.args)], **{"capture-output": True})
    if "return" not in pid: sys.exit(str(pid))
    for _ in range(600):
        r = call("guest-exec-status", pid=pid["return"]["pid"])["return"]
        if r["exited"]: break
        time.sleep(0.2)
    for k in ("out-data", "err-data"): sys.stdout.write(base64.b64decode(r.get(k, "")).decode(errors="replace"))
    sys.exit(r.get("exitcode", 1))
