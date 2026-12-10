#!/usr/bin/env python3
"""Minimal read-only VPK v2 reader (stdlib).
  python3 scripts/vpk.py list <pak01_dir.vpk> [substring]
  python3 scripts/vpk.py get  <pak01_dir.vpk> <path-in-vpk> <out-file>
"""
import struct, sys
from pathlib import Path


def read_cstr(f):
    b = bytearray()
    while (c := f.read(1)) not in (b"\x00", b""):
        b += c
    return b.decode("utf-8", "replace")


def index(vpk):
    entries = {}
    with open(vpk, "rb") as f:
        sig, ver, tree = struct.unpack("<III", f.read(12))
        assert sig == 0x55AA1234, "not a VPK"
        f.read(16 if ver == 2 else 0)
        header = f.tell()
        while ext := read_cstr(f):
            while (d := read_cstr(f)):
                while (name := read_cstr(f)):
                    crc, pre, arch, off, length, _ = struct.unpack("<IHHIIH", f.read(18))
                    preload = f.read(pre)
                    p = ("" if d == " " else d + "/") + name + "." + ext
                    entries[p] = (arch, off, length, preload, header + tree)
    return entries


def get(vpk, entries, path):
    arch, off, length, preload, data_start = entries[path]
    if length == 0:
        return preload
    if arch == 0x7FFF:
        src, off = vpk, data_start + off
    else:
        src = vpk.replace("_dir.vpk", f"_{arch:03d}.vpk")
    with open(src, "rb") as f:
        f.seek(off)
        return preload + f.read(length)


if __name__ == "__main__":
    cmd, vpk = sys.argv[1], sys.argv[2]
    e = index(vpk)
    if cmd == "list":
        sub = sys.argv[3].lower() if len(sys.argv) > 3 else ""
        for p in sorted(e):
            if sub in p.lower():
                print(p, e[p][2] + len(e[p][3]))
    else:
        Path(sys.argv[4]).write_bytes(get(vpk, e, sys.argv[3]))
