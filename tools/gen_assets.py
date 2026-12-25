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
ANDESITE = (136, 136, 136, 255)
ANDESITE_DARK = (94, 94, 94, 255)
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


def wheel_pixels(large=False):
    # A spoked wheel seen face-on: brass hub and rim, iron spokes, transparent
    # outside the rim. Authored here, never read from the jar.
    px = [[(0, 0, 0, 0)] * 16 for _ in range(16)]
    rim = 6.6 if large else 5.4
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if d > rim + 1.2:
                continue
            if d > rim - 0.5:
                px[y][x] = BRASS_DARK if (x + y) % 2 else BRASS
            elif d < 1.8:
                px[y][x] = BRASS
            elif x in (7, 8) or y in (7, 8):
                px[y][x] = IRON_DARK
            else:
                px[y][x] = IRON
    return px


def wheel_model(texture, radius, handle_x):
    def faces():
        return {side: {"texture": "wheel"} for side in ("down", "up", "north", "south", "west", "east")}

    return {
        "textures": {"wheel": f"createconnected:block/{texture}"},
        "elements": [
            # Axle straight through the block along y (blockstate rotates it).
            {"from": [7, 0, 7], "to": [9, 16, 9], "faces": faces()},
            # The wheel plate.
            {"from": [8 - radius, 7, 8 - radius], "to": [8 + radius, 9, 8 + radius], "faces": faces()},
            # The handle, offset from the axle toward the rim.
            {"from": [handle_x, 9, 7], "to": [handle_x + 2, 12, 9], "faces": faces()},
        ],
    }


# The model rotation for each handle side, mirroring the upstream blockstate
# convention: the wheel model turns with `facing`, while `axis` is a state
# (upstream rotates on facing alone, axis independent).
FACING_ROTATION = {
    "down": {"x": 180},
    "up": {},
    "north": {"x": 90},
    "south": {"x": 90, "y": 180},
    "west": {"x": 90, "y": 270},
    "east": {"x": 90, "y": 90},
}


def wheel_blockstates(block):
    variants = {}
    for axis in ("x", "y", "z"):
        for facing, rot in FACING_ROTATION.items():
            for speed in ("rev", "stop", "fwd"):
                for waterlogged in ("false", "true"):
                    entry = {"model": f"createconnected:block/{block}"}
                    entry.update(rot)
                    variants[f"axis={axis},facing={facing},speed={speed},waterlogged={waterlogged}"] = entry
    return {"variants": variants}


def wheel_files(files, block, texture, radius, handle_x):
    files[f"textures/block/{texture}.png"] = png_rgba(16, 16, wheel_pixels(radius > 6))
    files[f"models/block/{block}.json"] = (json.dumps(wheel_model(texture, radius, handle_x), indent=2) + "\n").encode()
    files[f"blockstates/{block}.json"] = (json.dumps(wheel_blockstates(block), indent=2) + "\n").encode()
    files[f"items/{block}.json"] = (
        json.dumps(
            {"model": {"type": "minecraft:model", "model": f"createconnected:block/{block}"}},
            indent=2,
        )
        + "\n"
    ).encode()


def cross_pixels():
    # An iron plate with a brass cross groove: the crossing the connector
    # isolates (a shaft may pass along the axis the cross marks).
    px = blank(IRON)
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                px[y][x] = IRON_DARK
            elif x in (6, 7, 8, 9) or y in (6, 7, 8, 9):
                px[y][x] = BRASS if (x + y) % 3 else BRASS_DARK
            elif x in (7, 8) and y in (7, 8):
                px[y][x] = HUB
    return px


def encased_cross_pixels(casing):
    # The cross connector's plate in the casing's own material, the crossing
    # groove in the other metal: andesite casing over a brass cross, brass
    # casing over an iron cross. Authored here, never read from the jar.
    if casing == "andesite":
        base, dark, groove, groove_dark = ANDESITE, ANDESITE_DARK, BRASS, BRASS_DARK
    else:
        base, dark, groove, groove_dark = BRASS, BRASS_DARK, IRON, IRON_DARK
    px = blank(base)
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                px[y][x] = dark
            elif x in (6, 7, 8, 9) or y in (6, 7, 8, 9):
                px[y][x] = groove if (x + y) % 3 else groove_dark
            elif x in (7, 8) and y in (7, 8):
                px[y][x] = HUB
    return px


def parallel_pixels():
    # Two brass bars running side by side over an iron plate.
    px = blank(IRON)
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                px[y][x] = IRON_DARK
            elif y in (3, 4, 11, 12):
                px[y][x] = BRASS if x % 2 else BRASS_DARK
            elif y in (5, 10):
                px[y][x] = HUB
    return px


def six_way_pixels():
    # A hub with six studs: one out of each face.
    px = blank(IRON)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if x in (0, 15) or y in (0, 15):
                px[y][x] = IRON_DARK
            elif d < 2.2:
                px[y][x] = BRASS
            elif d < 3.4:
                px[y][x] = HUB
            elif d < 6.2 and (x in (6, 7, 8, 9) or y in (6, 7, 8, 9)):
                px[y][x] = BRASS_DARK
    return px


def bridge_pixels(destination=False):
    # A ringed port: the source is the lit iris, the destination the socket.
    px = blank(IRON)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if x in (0, 15) or y in (0, 15):
                px[y][x] = IRON_DARK
            elif d > 6.2:
                px[y][x] = IRON_LIGHT
            elif d > 4.4:
                px[y][x] = BRASS_DARK if (x + y) % 2 else BRASS
            elif d > 1.6:
                px[y][x] = HUB if destination else (FUSE if d < 3.0 else BRASS)
            else:
                px[y][x] = (0, 0, 0, 0) if destination else BRASS
    return px


def inverted_clutch_pixels(powered):
    # An iron clutch housing with a brass axle collar and a redstone indicator
    # plate: dark when uncoupled, lit when powered (the coupling condition).
    px = blank(IRON)
    for y in range(16):
        for x in range(16):
            if x in (0, 15) or y in (0, 15):
                px[y][x] = IRON_DARK
            elif x in (6, 7, 8, 9):
                px[y][x] = BRASS if y % 2 == 0 else BRASS_DARK
            elif (4 <= y <= 11) and (2 <= x <= 4 or 11 <= x <= 13):
                px[y][x] = FUSE if powered else HUB
            elif x in (5, 10):
                px[y][x] = IRON_LIGHT
    return px


def cube_model(texture):
    faces = {side: {"texture": "all"} for side in ("down", "up", "north", "south", "west", "east")}
    return {
        "textures": {"all": f"createconnected:block/{texture}"},
        "elements": [{"from": [0, 0, 0], "to": [16, 16, 16], "faces": faces}],
    }


def inverted_clutch_files(files):
    # Upstream's blockstate has 6 variants (axis x|y|z x powered false|true),
    # the same axis rotations as the jar's blockstate.
    for powered, texture, suffix in (
        (False, "inverted_clutch_off", "inverted_clutch"),
        (True, "inverted_clutch_on", "inverted_clutch_powered"),
    ):
        files[f"textures/block/{texture}.png"] = png_rgba(
            16, 16, inverted_clutch_pixels(powered)
        )
        files[f"models/block/{suffix}.json"] = (
            json.dumps(cube_model(texture), indent=2) + "\n"
        ).encode()
    variants = {}
    for axis, rot in AXIS_ROTATION.items():
        for powered in ("false", "true"):
            model = "createconnected:block/inverted_clutch" if powered == "false" else "createconnected:block/inverted_clutch_powered"
            entry = {"model": model}
            entry.update(rot)
            variants[f"axis={axis},powered={powered}"] = entry
    files["blockstates/inverted_clutch.json"] = (
        json.dumps({"variants": variants}, indent=2) + "\n"
    ).encode()
    files["items/inverted_clutch.json"] = (
        json.dumps(
            {"model": {"type": "minecraft:model", "model": "createconnected:block/inverted_clutch"}},
            indent=2,
        )
        + "\n"
    ).encode()


AXIS_ROTATION = {"x": {"x": 90, "y": 90}, "y": {}, "z": {"x": 90, "y": 180}}


def junction_files(files, block, texture, pixels, by="axis"):
    files[f"textures/block/{texture}.png"] = png_rgba(16, 16, pixels)
    files[f"models/block/{block}.json"] = (json.dumps(cube_model(texture), indent=2) + "\n").encode()
    variants = {}
    if by == "axis":
        for axis, rot in AXIS_ROTATION.items():
            entry = {"model": f"createconnected:block/{block}"}
            entry.update(rot)
            variants[f"axis={axis}"] = entry
    else:
        for facing, rot in FACING_ROTATION.items():
            entry = {"model": f"createconnected:block/{block}"}
            entry.update(rot)
            variants[f"facing={facing}"] = entry
    files[f"blockstates/{block}.json"] = (json.dumps({"variants": variants}, indent=2) + "\n").encode()


def vertical_item_files(files, item, texture):
    # The vertical item variant of a gearbox: the same block, drawn as a slim
    # pillar carrying its texture, so the icon reads as the other item form.
    faces = {side: {"texture": "all"} for side in ("down", "up", "north", "south", "west", "east")}
    model = {
        "textures": {"all": f"createconnected:block/{texture}"},
        "elements": [{"from": [4, 0, 4], "to": [12, 16, 12], "faces": faces}],
    }
    files[f"models/item/{item}.json"] = (json.dumps(model, indent=2) + "\n").encode()
    files[f"items/{item}.json"] = (
        json.dumps(
            {"model": {"type": "minecraft:model", "model": f"createconnected:item/{item}"}},
            indent=2,
        )
        + "\n"
    ).encode()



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
    wheel_files(files, "crank_wheel", "crank_wheel", 6, 12)
    wheel_files(files, "large_crank_wheel", "large_crank_wheel", 7, 13)
    junction_files(files, "cross_connector", "cross_connector", cross_pixels())
    for casing in ("andesite", "brass"):
        block = f"{casing}_encased_cross_connector"
        junction_files(files, block, block, encased_cross_pixels(casing))
    junction_files(files, "parallel_gearbox", "parallel_gearbox", parallel_pixels())
    junction_files(files, "six_way_gearbox", "six_way_gearbox", six_way_pixels())
    junction_files(files, "kinetic_bridge", "kinetic_bridge", bridge_pixels(), by="facing")
    junction_files(
        files,
        "kinetic_bridge_destination",
        "kinetic_bridge_destination",
        bridge_pixels(destination=True),
        by="facing",
    )
    vertical_item_files(files, "vertical_parallel_gearbox", "parallel_gearbox")
    vertical_item_files(files, "vertical_six_way_gearbox", "six_way_gearbox")
    inverted_clutch_files(files)
    for block in (
        "cross_connector",
        "andesite_encased_cross_connector",
        "brass_encased_cross_connector",
        "parallel_gearbox",
        "six_way_gearbox",
        "kinetic_bridge",
    ):
        files[f"items/{block}.json"] = (
            json.dumps(
                {"model": {"type": "minecraft:model", "model": f"createconnected:block/{block}"}},
                indent=2,
            )
            + "\n"
        ).encode()
    lang = {
        "block.createconnected.shear_pin": "Shear Pin",
        "block.createconnected.crank_wheel": "Crank Wheel",
        "block.createconnected.large_crank_wheel": "Large Crank Wheel",
        "block.createconnected.cross_connector": "Cross Connector",
        "block.createconnected.andesite_encased_cross_connector": "Andesite Encased Cross Connector",
        "block.createconnected.brass_encased_cross_connector": "Brass Encased Cross Connector",
        "block.createconnected.parallel_gearbox": "Parallel Gearbox",
        "block.createconnected.six_way_gearbox": "Six-Way Gearbox",
        "block.createconnected.kinetic_bridge": "Kinetic Bridge",
        "block.createconnected.kinetic_bridge_destination": "Kinetic Bridge Destination",
        "item.createconnected.vertical_parallel_gearbox": "Vertical Parallel Gearbox",
        "item.createconnected.vertical_six_way_gearbox": "Vertical Six-Way Gearbox",
        "block.createconnected.inverted_clutch": "Inverted Clutch",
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
