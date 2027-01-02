#!/usr/bin/python3
"""Film the start of a VM of 1920x1080, 15 pictures a second, and type the passphrase of the disk when it is asked.

In the VM container: film.py <vm name> <folder> <seconds> <passphrase>. Takes 4 MB a picture.
"""
import json, socket, sys, time, os
name, folder, seconds, text = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
s = socket.socket(socket.AF_UNIX); s.connect(f"/vm/{name}.qmp"); f = s.makefile("rw"); f.readline()
def q(**c):
    f.write(json.dumps(c) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
q(execute="qmp_capabilities")
def pixel(path, x, y):
    with open(path, "rb") as p:
        p.readline(); w, h = map(int, p.readline().split()); p.readline(); start = p.tell()
        if (w, h) != (1920, 1080): return None
        p.seek(start + (y * w + x) * 3); return tuple(p.read(3))
start = time.time(); n = 0; asked = None; keys = list(text) + ["ret"]; log = open(f"{folder}/times", "w")
while time.time() - start < seconds:
    t = time.time() - start; path = f"{folder}/{n:04}.ppm"; q(execute="screendump", arguments={"filename": path}); log.write(f"{n} {t:.3f}\n"); n += 1
    if asked is None and (p := pixel(path, 960, 744)) and p[0] > 150: asked = t; print("asked", t)
    if asked is not None and keys and t > asked + 1.2 + (len(text) + 1 - len(keys)) * 0.22:
        q(execute="send-key", arguments={"keys": [{"type": "qcode", "data": keys.pop(0)}], "hold-time": 40})
    time.sleep(max(0, start + n / 15 - time.time()))
print(n, "pictures")
