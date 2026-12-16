#!/usr/bin/env python3
"""Regenerate every Create: Connected asset from code constants — no jar reads.

Run:  python3 tools/gen_assets.py          # write assets/ + icon.png
      python3 tools/gen_assets.py --check  # exit 1 if files differ from generated

The upstream jar's assets are never read here; every texture pixel, model box
and lang string is authored in this file. The slice evidence records the
sha256 comparison against the jar's texture entries (0 matches expected).
"""
import json
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets" / "createconnected"


def png_rgba(width, height, pixels):
    """pixels: list of rows, each a list of (r, g, b, a). Minimal PNG encoder."""

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    raw = b"".join(b"\x00" + b"".join(struct.pack("4B", *px) for px in row) for row in pixels)
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")


IRON = (150, 143, 138, 255)
IRON_DARK = (102, 98, 94, 255)
IRON_LIGHT = (186, 180, 175, 255)
BRASS = (205, 164, 82, 255)
BRASS_DARK = (158, 124, 52, 255)
FUSE = (196, 84, 60, 255)
HUB = (70, 66, 62, 255)


def blank(color):
    return [[color] * 16 for _ in range(16)]


def pin_side():
    # A plain iron bar with a brass collar near the top and a darkened,
    # scored shear notch below it — the weak point is drawn on the texture.
    px = blank(IRON)
    for y in range(16):
        for x in range(16):
            if x in (0, 15):
                px[y][x] = IRON_DARK
            elif y in (2, 6):
                px[y][x] = BRASS if x % 2 == 0 else BRASS_DARK
            elif y in (3, 4, 5):
                px[y][x] = BRASS_DARK if x % 2 else BRASS
            elif y == 9:
                px[y][x] = FUSE
            elif y in (10, 11):
                px[y][x] = IRON_DARK
            elif y in (0, 15):
                px[y][x] = IRON_LIGHT
    return px


def pin_end():
    px = blank(IRON_LIGHT)
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                px[y][x] = IRON_DARK
            elif x in (7, 8) and y in (7, 8):
                px[y][x] = FUSE
            elif 5 <= x <= 10 and 5 <= y <= 10:
                px[y][x] = IRON
    return px


def icon_pixels(size=64):
    px = [[(0, 0, 0, 0)] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            if size * 0.38 <= x <= size * 0.62:
                if size * 0.30 <= y <= size * 0.40 or size * 0.60 <= y <= size * 0.70:
                    px[y][x] = BRASS_DARK if (x + y) % 4 else BRASS
                elif size * 0.48 <= y <= size * 0.52:
                    px[y][x] = FUSE
                elif size * 0.44 <= y <= size * 0.56:
                    px[y][x] = IRON_DARK
                else:
                    px[y][x] = IRON
    return px


def pin_model():
    return {
        "textures": {
            "side": "createconnected:block/shear_pin_side",
            "end": "createconnected:block/shear_pin_end",
        },
        "elements": [
            {
                "from": [6, 0, 6],
                "to": [10, 16, 10],
                "faces": {
                    "down": {"texture": "end"},
                    "up": {"texture": "end"},
                    "north": {"texture": "side"},
                    "south": {"texture": "side"},
                    "west": {"texture": "side"},
                    "east": {"texture": "side"},
                },
            }
        ],
    }


def blockstates():
    variants = {}
    for axis, rot in (("x", {"x": 90, "y": 90}), ("y", {}), ("z", {"x": 90, "y": 180})):
        for speed in ("rev", "stop", "fwd"):
            entry = {"model": "createconnected:block/shear_pin"}
            entry.update(rot)
            variants[f"axis={axis},speed={speed}"] = entry
    variants[""] = {"model": "createconnected:block/shear_pin"}
    return {"variants": variants}


def generated():
    files = {}
    files["textures/block/shear_pin_side.png"] = png_rgba(16, 16, pin_side())
    files["textures/block/shear_pin_end.png"] = png_rgba(16, 16, pin_end())
    files["models/block/shear_pin.json"] = (json.dumps(pin_model(), indent=2) + "\n").encode()
    files["blockstates/shear_pin.json"] = (json.dumps(blockstates(), indent=2) + "\n").encode()
    files["items/shear_pin.json"] = (
        json.dumps(
            {"model": {"type": "minecraft:model", "model": "createconnected:block/shear_pin"}},
            indent=2,
        )
        + "\n"
    ).encode()
    lang = {
        "block.createconnected.shear_pin": "Shear Pin",
        "itemGroup.createconnected.main": "Create: Connected",
    }
    files["lang/en_us.json"] = (json.dumps(lang, indent=2) + "\n").encode()
    return files


def main():
    check = "--check" in sys.argv[1:]
    files = generated()
    files["../icon.png"] = png_rgba(64, 64, icon_pixels())
    bad = []
    for rel, data in sorted(files.items()):
        path = (ASSETS / rel).resolve() if not rel.startswith("..") else (ROOT / "icon.png")
        if check:
            if not path.exists() or path.read_bytes() != data:
                bad.append(str(path))
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            print(f"wrote {path.relative_to(ROOT)} ({len(data)} B)")
    if check:
        if bad:
            print("stale generated files:")
            for p in bad:
                print(" ", p)
            return 1
        print(f"all {len(files)} generated files current")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
