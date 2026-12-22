#!/usr/bin/env python3
"""Generate Terxo Bold T Cursor launcher PNGs with only the stdlib.

Used in CI so the repository needs no binary icon files: forest-green
background, white bold T, green cursor block (1024-space coordinates).
"""
import os
import struct
import sys
import zlib

BG = (0x0B, 0x3D, 0x2E)
WHITE = (0xFF, 0xFF, 0xFF)
GREEN = (0x2E, 0xE6, 0x6B)
RECTS = [
    (325, 349, 715, 443, WHITE),   # T top bar (smaller, Pazec-style margin)
    (468, 443, 558, 696, WHITE),   # T stem
    (602, 618, 715, 696, GREEN),   # cursor block
]


def png_bytes(size):
    rows = []
    for y in range(size):
        row = bytearray()
        cy = (y + 0.5) * 1024 / size
        for x in range(size):
            cx = (x + 0.5) * 1024 / size
            color = BG
            for x0, y0, x1, y1, c in RECTS:
                if x0 <= cx < x1 and y0 <= cy < y1:
                    color = c
            row += bytes(color)
        rows.append(b"\x00" + bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr)
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def main():
    res = sys.argv[1]  # .../app/src/main/res
    for name, size in [("mipmap-mdpi", 48), ("mipmap-hdpi", 72),
                       ("mipmap-xhdpi", 96), ("mipmap-xxhdpi", 144),
                       ("mipmap-xxxhdpi", 192)]:
        data = png_bytes(size)
        for fn in ("ic_launcher.png", "ic_launcher_round.png"):
            path = os.path.join(res, name, fn)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
    print("Terxo launcher icons generated")


if __name__ == "__main__":
    main()
