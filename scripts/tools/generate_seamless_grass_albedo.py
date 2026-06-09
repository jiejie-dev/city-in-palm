#!/usr/bin/env python3
"""Generate a truly tileable grass albedo PNG for terrain (stdlib only)."""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path


OUTPUT = Path(__file__).resolve().parents[2] / "assets/textures/terrain/grass_albedo_seamless.png"
SIZE = 1024


def _hash(x: float, y: float) -> float:
    return math.sin(x * 127.1 + y * 311.7) * 43758.5453 % 1.0


def _smooth_noise(x: float, y: float) -> float:
    x0 = math.floor(x)
    y0 = math.floor(y)
    fx = x - x0
    fy = y - y0
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = _hash(x0, y0)
    b = _hash(x0 + 1.0, y0)
    c = _hash(x0, y0 + 1.0)
    d = _hash(x0 + 1.0, y0 + 1.0)
    return (a * (1 - ux) + b * ux) * (1 - uy) + (c * (1 - ux) + d * ux) * uy


def _fbm(x: float, y: float, octaves: int = 5) -> float:
    value = 0.0
    amplitude = 0.5
    frequency = 1.0
    for _ in range(octaves):
        value += amplitude * _smooth_noise(x * frequency, y * frequency)
        frequency *= 2.03
        amplitude *= 0.5
    return value


def _grass_color(u: float, v: float) -> tuple[int, int, int]:
    # u,v in [0,1) — periodic sampling coordinates
    x = u * SIZE
    y = v * SIZE

    macro = _fbm(u * 8.0, v * 8.0)
    patch = _fbm(u * 18.0 + 3.7, v * 18.0 + 9.2)
    fine = _smooth_noise(u * 96.0, v * 96.0)

    # 草叶方向感：周期 sin，天然无缝
    blade = math.sin(u * math.tau * 48.0 + _fbm(u * 32.0, v * 32.0) * 2.5)
    blade *= math.cos(v * math.tau * 37.0 + patch * 1.8)

    green = 0.30 + macro * 0.12 + patch * 0.08 + fine * 0.04 + blade * 0.015
    green = max(0.0, min(1.0, green))

    red = green * (0.72 + fine * 0.06)
    blue = green * (0.52 + macro * 0.05)
    return int(red * 255), int(green * 255), int(blue * 255)


def _write_png(path: Path, width: int, height: int, rgb_rows: list[bytes]) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = b"".join(b"\x00" + row for row in rgb_rows)
    compressed = zlib.compress(raw, 9)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def generate(path: Path = OUTPUT, size: int = SIZE) -> Path:
    rows: list[bytes] = []
    for y in range(size):
        row = bytearray()
        v = y / size
        for x in range(size):
            u = x / size
            r, g, b = _grass_color(u, v)
            row.extend((r, g, b))
        rows.append(bytes(row))
    _write_png(path, size, size, rows)
    return path


def edge_mismatch_score(path: Path) -> float:
    data = path.read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    pos = 8
    width = height = 0
    idat = b""
    while pos < len(data):
        ln = struct.unpack(">I", data[pos : pos + 4])[0]
        pos += 4
        typ = data[pos : pos + 4]
        pos += 4
        chunk = data[pos : pos + ln]
        pos += ln + 4
        if typ == b"IHDR":
            width, height = struct.unpack(">II", chunk[:8])
        elif typ == b"IDAT":
            idat += chunk
    rows = zlib.decompress(idat)
    stride = 1 + width * 3
    px = []
    off = 0
    prev = [0] * (width * 3)
    for _y in range(height):
        _filt = rows[off]
        off += 1
        cur = list(rows[off : off + width * 3])
        off += width * 3
        if _filt == 1:
            for i in range(len(cur)):
                cur[i] = (cur[i] + (prev[i] if i >= 3 else 0)) & 255
        prev = cur
        px.append(cur)

    diffs = []
    for x in range(width):
        top = px[0][x * 3 : x * 3 + 3]
        bot = px[height - 1][x * 3 : x * 3 + 3]
        diffs.append(sum(abs(a - b) for a, b in zip(top, bot)) / 3)
    for y in range(height):
        left = px[y][0:3]
        right = px[y][(width - 1) * 3 : width * 3]
        diffs.append(sum(abs(a - b) for a, b in zip(left, right)) / 3)
    return sum(diffs) / len(diffs)


if __name__ == "__main__":
    out = generate()
    score = edge_mismatch_score(out)
    print(f"Wrote {out}")
    print(f"edge_mismatch_avg={score:.4f} (lower is better, seamless ~= 0)")
