#!/usr/bin/env python3
"""Genera il pacchetto di sfondi "Pro" di ABT Wallet.

Produce immagini PNG ad alta risoluzione (gradienti, bagliori, trame e grana)
e le converte in JPEG con sips. Nessuna dipendenza esterna oltre a sips.
"""

import math
import os
import random
import struct
import subprocess
import sys
import zlib
from multiprocessing import Pool

SIZE = int(sys.argv[2]) if len(sys.argv) > 2 else 2048
COUNT = int(sys.argv[1]) if len(sys.argv) > 1 else 16
OUT = sys.argv[3] if len(sys.argv) > 3 else "art"

PALETTES = [
    ((0.05, 0.14, 0.34), (0.10, 0.46, 0.98), (0.45, 0.86, 1.00)),
    ((0.10, 0.04, 0.26), (0.55, 0.18, 0.95), (0.98, 0.45, 0.82)),
    ((0.02, 0.16, 0.14), (0.12, 0.72, 0.52), (0.65, 0.98, 0.72)),
    ((0.22, 0.06, 0.02), (0.92, 0.36, 0.12), (1.00, 0.78, 0.38)),
    ((0.04, 0.08, 0.12), (0.32, 0.42, 0.62), (0.86, 0.92, 1.00)),
    ((0.16, 0.05, 0.10), (0.86, 0.18, 0.42), (1.00, 0.62, 0.55)),
    ((0.03, 0.10, 0.20), (0.18, 0.62, 0.86), (0.55, 0.95, 0.92)),
    ((0.08, 0.09, 0.04), (0.55, 0.58, 0.16), (0.88, 0.94, 0.52)),
]

NOISE_OFFSET = [((n - 128) / 255.0) * 0.075 for n in range(256)]


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def write_png(path: str, raw: bytearray) -> None:
    header = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0)
    with open(path, "wb") as handle:
        handle.write(b"\x89PNG\r\n\x1a\n")
        handle.write(chunk(b"IHDR", header))
        handle.write(chunk(b"IDAT", zlib.compress(bytes(raw), 1)))
        handle.write(chunk(b"IEND", b""))


def render(index: int) -> str:
    rng = random.Random(index * 7919 + 101)
    base_a, base_b, glow = PALETTES[(index - 1) % len(PALETTES)]

    glows = []
    for _ in range(6):
        glows.append((
            rng.uniform(0, SIZE),
            rng.uniform(0, SIZE),
            rng.uniform(0.16, 0.55) * SIZE,
            rng.uniform(0.25, 0.85),
        ))
    angle = rng.uniform(0, math.pi)
    cos_a, sin_a = math.cos(angle), math.sin(angle)
    spacing = rng.uniform(20, 34)
    arc_r = rng.uniform(0.3, 0.65) * SIZE
    arc_cx = rng.uniform(0.2, 0.8) * SIZE
    arc_cy = rng.uniform(0.2, 0.8) * SIZE
    arc_width = rng.uniform(1.2, 3.0)

    noise = rng.randbytes(SIZE * SIZE * 3)
    raw = bytearray(SIZE * (SIZE * 3 + 1))
    half = SIZE / 2.0

    for y in range(SIZE):
        row = y * (SIZE * 3 + 1)
        raw[row] = 0
        ty = y / SIZE
        dy = (y - half) / half
        for x in range(SIZE):
            tx = x / SIZE
            t = (tx + ty) * 0.5
            r = base_a[0] + (base_b[0] - base_a[0]) * t
            g = base_a[1] + (base_b[1] - base_a[1]) * t
            b = base_a[2] + (base_b[2] - base_a[2]) * t

            for gx, gy, gr, gs in glows:
                dx = x - gx
                dyy = y - gy
                dist2 = dx * dx + dyy * dyy
                if dist2 < gr * gr * 4:
                    falloff = math.exp(-dist2 / (gr * gr))
                    amount = falloff * gs * 0.55
                    r += glow[0] * amount
                    g += glow[1] * amount
                    b += glow[2] * amount

            # Anello sottile luminoso.
            ax = x - arc_cx
            ay = y - arc_cy
            ring = math.sqrt(ax * ax + ay * ay) - arc_r
            if -arc_width <= ring <= arc_width:
                edge = 1.0 - abs(ring) / arc_width
                r += glow[0] * 0.10 * edge
                g += glow[1] * 0.10 * edge
                b += glow[2] * 0.10 * edge

            # Griglia inclinata appena percettibile.
            projected = x * cos_a + y * sin_a
            if projected % spacing < 1.0:
                r += 0.035
                g += 0.035
                b += 0.035

            # Vignettatura.
            dx = tx - 0.5
            dyy = ty - 0.5
            v = 1.0 - 0.55 * (dx * dx + dyy * dyy) * 2.4
            if v < 0.35:
                v = 0.35

            n = noise[(y * SIZE + x) * 3]
            grain = NOISE_OFFSET[n]

            r = (r * v + grain) * 255.0
            g = (g * v + grain) * 255.0
            b = (b * v + grain) * 255.0

            offset = row + 1 + x * 3
            raw[offset] = 0 if r < 0 else (255 if r > 255 else int(r))
            raw[offset + 1] = 0 if g < 0 else (255 if g > 255 else int(g))
            raw[offset + 2] = 0 if b < 0 else (255 if b > 255 else int(b))

    png_path = os.path.join(OUT, "art%02d.png" % index)
    write_png(png_path, raw)
    return png_path


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    with Pool(processes=min(8, os.cpu_count() or 4)) as pool:
        paths = pool.map(render, range(1, COUNT + 1))
    for path in paths:
        jpg = path[:-4] + ".jpg"
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "92", path, "--out", jpg],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        os.remove(path)
        print(os.path.basename(jpg), os.path.getsize(jpg))


if __name__ == "__main__":
    main()
