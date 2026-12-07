#!/usr/bin/env python3
import math
import os
import struct
import zlib

ASSET_DIR = os.path.join(
    os.path.dirname(os.path.abspath(__file__)),
    "..",
    "AODashboard",
    "Resources",
    "Assets.xcassets",
    "AppIcon.appiconset",
)

ICONS = {
    "Icon-20@1x.png": 20,
    "Icon-20@2x.png": 40,
    "Icon-29@1x.png": 29,
    "Icon-29@2x.png": 58,
    "Icon-40@1x.png": 40,
    "Icon-40@2x.png": 80,
    "Icon-76@1x.png": 76,
    "Icon-76@2x.png": 152,
    "Icon-83.5@2x.png": 167,
    "Icon-1024.png": 1024,
}

TOP = (0.047, 0.074, 0.129)
BOTTOM = (0.016, 0.024, 0.047)
WHITE = (0.925, 0.941, 0.973)
TEAL = (0.176, 0.831, 0.749)

CENTER_X = 0.5
CENTER_Y = 0.44
RADIUS = 0.255
RING = 0.072
ARC_START = -35.0
ARC_END = 125.0


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def blend(dst, src, alpha):
    alpha = max(0.0, min(1.0, alpha))
    return tuple(dst[i] + (src[i] - dst[i]) * alpha for i in range(3))


def smoothstep(edge0, edge1, x):
    if edge0 == edge1:
        return 0.0 if x < edge0 else 1.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def segment_distance(px, py, ax, ay, bx, by):
    vx = bx - ax
    vy = by - ay
    wx = px - ax
    wy = py - ay
    length_sq = vx * vx + vy * vy
    t = 0.0 if length_sq == 0.0 else max(0.0, min(1.0, (wx * vx + wy * vy) / length_sq))
    return math.hypot(px - (ax + vx * t), py - (ay + vy * t))


def coverage(distance, aa):
    return 1.0 - smoothstep(-aa, aa, distance)


def pixel(u, v, aa):
    color = mix(TOP, BOTTOM, max(0.0, min(1.0, u * 0.35 + v * 0.65)))

    ring_distance = abs(math.hypot(u - CENTER_X, v - CENTER_Y) - RADIUS) - RING * 0.5
    ring_alpha = coverage(ring_distance, aa)
    if ring_alpha > 0.0:
        angle = math.degrees(math.atan2(u - CENTER_X, CENTER_Y - v))
        arc_alpha = ring_alpha * smoothstep(ARC_START - 2.0, ARC_START + 2.0, angle) * (
            1.0 - smoothstep(ARC_END - 2.0, ARC_END + 2.0, angle)
        )
        color = blend(color, WHITE, ring_alpha * 0.95)
        color = blend(color, TEAL, arc_alpha)
        color = blend(color, WHITE, arc_alpha * -0.35)

    minute_distance = (
        segment_distance(u, v, CENTER_X, CENTER_Y, CENTER_X, 0.205) - 0.021
    )
    color = blend(color, WHITE, coverage(minute_distance, aa))

    hour_distance = (
        segment_distance(u, v, CENTER_X, CENTER_Y, 0.665, 0.44) - 0.028
    )
    color = blend(color, TEAL, coverage(hour_distance, aa))

    hub_distance = math.hypot(u - CENTER_X, v - CENTER_Y) - 0.034
    color = blend(color, WHITE, coverage(hub_distance, aa))

    return color


def render_row(size, y):
    aa = 1.0 / size
    v = (y + 0.5) / size
    row = bytearray()
    row.append(0)
    for x in range(size):
        u = (x + 0.5) / size
        r, g, b = pixel(u, v, aa)
        row.extend(
            (
                max(0, min(255, int(r * 255.0 + 0.5))),
                max(0, min(255, int(g * 255.0 + 0.5))),
                max(0, min(255, int(b * 255.0 + 0.5))),
                255,
            )
        )
    return row


def chunk(tag, data):
    return (
        struct.pack(">I", len(data))
        + tag
        + data
        + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    )


def write_png(path, size):
    raw = bytearray()
    for y in range(size):
        raw.extend(render_row(size, y))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as handle:
        handle.write(png)


def main():
    os.makedirs(ASSET_DIR, exist_ok=True)
    for name, size in ICONS.items():
        path = os.path.join(ASSET_DIR, name)
        write_png(path, size)
        print("%s %dx%d" % (name, size, size))


if __name__ == "__main__":
    main()
