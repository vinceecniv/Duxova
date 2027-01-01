#!/usr/bin/python3
"""Put the checksum for "Check this drive" in an ISO, like implantisomd5, but leave out the end.

That program always skips 15 sectors there. We skip everything from the place for the answer file on, so that
filling it in does not make the drive look damaged. checkisomd5 reads from the ISO how much to skip.
"""
import hashlib, runpy, sys
from pathlib import Path

SECTOR, CHUNK, FRAGMENTS, APPDATA = 2048, 32768, 20, slice(883, 1395)
reserved = runpy.run_path(str(Path(__file__).parent.parent / "packages/duxova/installer/answers"))["reserved"]
with open(sys.argv[1], "r+b") as iso:
    iso.seek(16 * SECTOR); volume = bytearray(iso.read(SECTOR))
    assert volume[:6] == b"\x01CD001", "no ISO"
    size = int.from_bytes(volume[84:88], "big") * SECTOR
    start, length = reserved(iso)
    assert start % SECTOR == 0 and start + length <= size, "the place for the answers is not inside the volume"
    assert size - start - length < 1 << 20, "something else comes after the place for the answers"
    total = start
    volume[APPDATA] = b" " * 512; iso.seek(16 * SECTOR); iso.write(volume); iso.seek(0)
    whole, sums, offset, before = hashlib.md5(), "", 0, 0
    while offset < total:
        data = iso.read(min(CHUNK, total - offset)); assert data
        whole.update(data)
        fragment = offset // (total // (FRAGMENTS + 1))
        if fragment != before: sums += "".join(f"{b:x}"[0] for b in whole.digest()[:3]); before = fragment
        offset += len(data)
    text = (f"ISO MD5SUM = {whole.hexdigest()};SKIPSECTORS = {(size - total) // SECTOR};RHLISOSTATUS=0;FRAGMENT SUMS = {sums};"
            f"FRAGMENT COUNT = {FRAGMENTS};THIS IS NOT THE SAME AS RUNNING MD5SUM ON THIS ISO!!").encode()
    assert len(text) <= 512 and len(sums) == 60
    volume[APPDATA] = text.ljust(512); iso.seek(16 * SECTOR); iso.write(volume)
