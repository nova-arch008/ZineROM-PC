#!/usr/bin/env python3
"""Convert an XWD root-window dump to PNG, optionally cropped.

Usage: xwd2png.py input.xwd output.png [x y width height]

Used by the QEMU diagnostic harness because QEMU's screendump returns
"no surface" on virtio-vga-gl GL scanouts.
"""
import struct
import sys
import zlib


def main():
    if len(sys.argv) not in (3, 7):
        raise SystemExit(__doc__ or "usage: xwd2png.py in.xwd out.png [x y w h]")
    src, dst = sys.argv[1], sys.argv[2]
    d = open(src, "rb").read()
    if len(d) < 100:
        raise SystemExit("short xwd header")
    h = struct.unpack(">25I", d[:100])
    header_size, width, height, byte_order = h[0], h[4], h[5], h[7]
    bpp, bytes_per_line, ncolors = h[11], h[12], h[19]
    red_mask, green_mask, blue_mask = h[14], h[15], h[16]
    off = header_size + ncolors * 12
    if width == 0 or height == 0 or bpp not in (16, 24, 32) or len(d) < off + bytes_per_line * height:
        raise SystemExit(f"bad xwd geometry {width}x{height} bpp={bpp} len={len(d)}")
    endian = "little" if byte_order == 0 else "big"
    bpp_bytes = bpp // 8

    def to8(v, mask):
        if not mask:
            return 0
        shift = (mask & -mask).bit_length() - 1
        maxv = mask >> shift
        return ((v & mask) >> shift) * 255 // maxv

    if len(sys.argv) == 7:
        cx, cy, cw, ch = map(int, sys.argv[3:7])
    else:
        cx, cy, cw, ch = 0, 0, width, height
    cx = max(0, min(cx, width - 1))
    cy = max(0, min(cy, height - 1))
    cw = max(1, min(cw, width - cx))
    ch = max(1, min(ch, height - cy))

    rows = []
    for y in range(cy, cy + ch):
        row = d[off + y * bytes_per_line: off + y * bytes_per_line + width * bpp_bytes]
        out = bytearray()
        for x in range(cx, cx + cw):
            i = x * bpp_bytes
            v = int.from_bytes(row[i:i + bpp_bytes], endian)
            out += bytes((to8(v, red_mask), to8(v, green_mask), to8(v, blue_mask)))
        rows.append(bytes(out))
    pix = b"".join(rows)

    def chunk(t, data):
        c = struct.pack(">I", len(data)) + t + data
        return c + struct.pack(">I", zlib.crc32(t + data) & 0xffffffff)

    raw = b"".join(b"\x00" + pix[y * cw * 3:(y + 1) * cw * 3] for y in range(ch))
    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", cw, ch, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 6))
        + chunk(b"IEND", b"")
    )
    open(dst, "wb").write(png)


if __name__ == "__main__":
    main()
