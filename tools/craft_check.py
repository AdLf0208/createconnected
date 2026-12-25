#!/usr/bin/env python3
"""Craft this port's recipes in the player's own 2x2 grid and in a real table.

Called by tools/e2e.sh with the open game's control socket and the ctl
binary, with the player in survival (the creative inventory has no crafting
grid). The 2x2 legs are the crank family:

  create_reborn:hand_crank + create_reborn:cogwheel       -> crank_wheel
  create_reborn:hand_crank + create_reborn:large_cogwheel -> large_crank_wheel

Then, with a crafting table at X Y Z, the gearbox derivatives, each from its
parent ingredients (the table's grid is slots 100-108 row-major, the result
200, and `ctl screen` reports craft_size 3):

  six_way_gearbox   lc / csc / cl       (2 large_cogwheel, 3 cogwheel, 1 andesite_casing)
  kinetic_bridge    ' b ' / scs / ' b ' (2 brass_casing, 1 clutch, 2 shaft)
  parallel_gearbox  shapeless           (1 gearbox + 1 large_cogwheel)
  cross_connector   ' s ' / sgs / ' s ' (1 gearbox + 4 shaft)

Each result is asserted in the result slot (id and count), taken into the
inventory, and every ingredient is asserted consumed. One control proves the
cross pattern is item-checked (stone where the gearbox goes leaves no result).
The cross connector is crafted last so the e2e can place it from the hotbar.

    python3 tools/craft_check.py SOCK CTL [X Y Z]
"""
import json
import subprocess
import sys

# The crafting table's grid, row-major, and its result slot (`ctl screen`).
GRID = {
    "tl": 100, "tm": 101, "tr": 102,
    "ml": 103, "mm": 104, "mr": 105,
    "bl": 106, "bm": 107, "br": 108,
}
RESULT = 200


def main():
    # Line-buffered so a killed process still leaves its last lines in the
    # hosted log (a piped stdout is block-buffered by default).
    sys.stdout.reconfigure(line_buffering=True)
    sys.stderr.reconfigure(line_buffering=True)
    argv = sys.argv[1:]
    if len(argv) not in (2, 5):
        raise SystemExit(__doc__)
    sock, ctl = argv[0], argv[1]
    table = argv[2:5] if len(argv) == 5 else None

    def run(*args):
        out = subprocess.run([ctl, "--socket", sock, *args], text=True, capture_output=True)
        try:
            return json.loads(out.stdout)
        except json.JSONDecodeError:
            raise SystemExit(f"ctl {' '.join(args)}: {out.stdout}{out.stderr}")

    def wait(ticks=4):
        run("wait", str(ticks))

    def close():
        try:
            run("close")
        except SystemExit:
            pass

    def slots():
        screen = {}
        for _ in range(3):
            screen = run("screen")
            if "slots" in screen:
                return screen["slots"]
            close()
            run("open-inventory")
            wait(5)
        raise SystemExit(f"no inventory menu: {screen}")

    def find(item, tries=5):
        for attempt in range(tries):
            for slot in slots():
                if slot.get("item") == item:
                    return slot["slot"]
            print(f"missing {item}, retrying ({attempt + 1}/{tries})", flush=True)
            wait(10)
        raise SystemExit(f"missing ingredient {item} in the menu/inventory")

    def result(tries=10):
        # The result slot is recomputed by the menu's server side; give a cold
        # runner a bounded window before deciding the grid does not match.
        for _ in range(tries):
            stack = [s for s in slots() if s["slot"] == RESULT]
            if stack and stack[0].get("item"):
                return stack[0]
            wait(5)
        return None

    def empty_hotbar_slot():
        for slot in slots():
            if slot["slot"] < 9 and not slot.get("item"):
                return slot["slot"]
        raise SystemExit("no empty hotbar slot for the crafted result")

    def grid(top=103):
        return {
            s["slot"]: s.get("item")
            for s in slots()
            if 100 <= s["slot"] <= top and s.get("item")
        }

    def take(want, label, ingredients, top=103):
        got = result()
        print(f"{label} -> {json.dumps(got)} (grid {json.dumps(grid(top))})", flush=True)
        if not got or got.get("item") != want or got.get("count") != 1:
            print(f"FAIL: expected 1 {want} in result slot, got {got}", file=sys.stderr)
            raise SystemExit(1)
        run("click-slot", str(RESULT))
        wait(5)
        target = empty_hotbar_slot()
        run("click-slot", str(target))
        wait(3)
        counts = run("inventory")["counts"]
        print(f"{label} after take (hotbar {target}): {json.dumps(counts)}", flush=True)
        if counts.get(want, 0) != 1:
            print(f"FAIL: {want} in inventory={counts.get(want, 0)}, want 1", file=sys.stderr)
            raise SystemExit(1)
        for ing in ingredients:
            if counts.get(ing, 0) != 0:
                print(f"FAIL: {ing} left={counts.get(ing, 0)}, want 0 (consumed)", file=sys.stderr)
                raise SystemExit(1)

    close()
    wait(3)
    run("open-inventory")
    wait(5)
    slots()  # ensure the grid screen is open

    run("command", "clear @s")
    run("give", "create_reborn:hand_crank", "1")
    run("give", "create_reborn:cogwheel", "1")
    run("give", "create_reborn:large_cogwheel", "1")
    wait(3)

    # Case 1: hand_crank + cogwheel. Shapeless matching is an exact multiset
    # (a vanilla rule): exactly one of each goes into the grid.
    src = find("create_reborn:hand_crank")
    run("click-slot", str(src))
    wait(1)
    run("click-slot", "100")
    wait(1)
    src = find("create_reborn:cogwheel")
    run("click-slot", str(src))
    wait(1)
    run("click-slot", "101")
    wait(2)
    take(
        "createconnected:crank_wheel",
        "hand_crank + cogwheel -> crank_wheel",
        ("create_reborn:hand_crank", "create_reborn:cogwheel"),
    )

    # Case 2: hand_crank + large_cogwheel; the grid is empty again after
    # case 1 consumed its ingredients.
    run("give", "create_reborn:hand_crank", "1")
    wait(3)
    src = find("create_reborn:hand_crank")
    run("click-slot", str(src))
    wait(1)
    run("click-slot", "100")
    wait(1)
    src = find("create_reborn:large_cogwheel")
    run("click-slot", str(src))
    wait(1)
    run("click-slot", "101")
    wait(2)
    take(
        "createconnected:large_crank_wheel",
        "hand_crank + large_cogwheel -> large_crank_wheel",
        ("create_reborn:hand_crank", "create_reborn:large_cogwheel"),
    )

    # Slice 21: the two shapeless conversion recipes, both in the 2x2 grid.
    # The first consumes the parent's clutch and yields our inverted clutch;
    # the second consumes that very inverted clutch and gives the parent's
    # clutch back. Both results and every ingredient consumption are asserted.
    run("command", "clear @s")
    run("give", "create_reborn:clutch", "1")
    wait(5)
    src = find("create_reborn:clutch")
    run("click-slot", str(src))
    wait(1)
    run("click-slot", "100")
    wait(2)
    take(
        "createconnected:inverted_clutch",
        "create_reborn:clutch -> inverted_clutch (conversion)",
        ("create_reborn:clutch",),
    )
    src = find("createconnected:inverted_clutch")
    run("click-slot", str(src))
    wait(1)
    run("click-slot", "100")
    wait(2)
    take(
        "create_reborn:clutch",
        "inverted_clutch -> create_reborn:clutch (reverse conversion)",
        ("createconnected:inverted_clutch",),
    )
    close()

    if table is None:
        print("craft PASS: both crank wheels and both conversions crafted, ingredients consumed", flush=True)
        return
    table_x, table_y, table_z = table

    # A fresh table (a replaced block entity, so the grid starts empty) and the
    # open menu. The player stands ~2.5 blocks off and aims at the table first:
    # `ctl interact` refuses a face the eye cannot see. The hand is empty when
    # the table is opened (a block item in hand would place instead), and the
    # ingredients are given afterwards, into the open menu's inventory.
    def setup(ingredients):
        close()
        wait(4)
        place_table = f"execute in minecraft:the_end run setblock {table_x} {table_y} {table_z} minecraft:crafting_table"
        run("command", f"execute in minecraft:the_end run setblock {table_x} {table_y} {table_z} minecraft:air")
        run("command", place_table)
        wait(2)
        run("command", f"execute in minecraft:the_end run tp @s {float(table_x) - 2.5} {float(table_y)} {float(table_z) + 0.5}")
        wait(3)
        run("command", "clear @s")
        wait(2)
        run("look-at-block", str(table_x), str(table_y), str(table_z), "up")
        wait(2)
        clicked = run("interact", str(table_x), str(table_y), str(table_z))
        print(f"  interact {table_x},{table_y},{table_z}: {json.dumps(clicked)}", flush=True)
        wait(5)
        screen = run("screen")
        if screen.get("craft_size") != 3:
            raise SystemExit(
                "FAIL: the crafting table did not open a 3x3 grid "
                f"(screen {screen.get('screen')!r}): {json.dumps(screen)[:300]}"
            )
        for item, n in ingredients:
            run("give", item, str(n))
        wait(3)

    # One pickup per target: a single held stack cannot fill several slots with
    # right-clicks while the count is what matters, and re-picking keeps the
    # remainder in the inventory slot it came from.
    def place(item, targets):
        for target in targets:
            origin = find(item)
            run("click-slot", str(origin))
            wait(1)
            run("click-slot", str(target), "right")
            wait(1)
            run("click-slot", str(origin))
            wait(1)

    # The four gearbox derivatives. Order matters: the cross connector is
    # crafted last and stays in the inventory for the e2e placement leg.
    setup([("create_reborn:large_cogwheel", 2), ("create_reborn:cogwheel", 4),
           ("create_reborn:andesite_casing", 1)])
    place("create_reborn:large_cogwheel", [GRID["tl"], GRID["br"]])
    place("create_reborn:cogwheel", [GRID["tm"], GRID["ml"], GRID["mr"], GRID["bm"]])
    place("create_reborn:andesite_casing", [GRID["mm"]])
    take(
        "createconnected:six_way_gearbox",
        "six-way gearbox (2 large cogwheel + 4 cogwheel + 1 andesite casing)",
        ("create_reborn:large_cogwheel", "create_reborn:cogwheel", "create_reborn:andesite_casing"),
        top=108,
    )

    setup([("create_reborn:brass_casing", 2), ("create_reborn:clutch", 1),
           ("create_reborn:shaft", 2)])
    place("create_reborn:brass_casing", [GRID["tm"], GRID["bm"]])
    place("create_reborn:clutch", [GRID["mm"]])
    place("create_reborn:shaft", [GRID["ml"], GRID["mr"]])
    take(
        "createconnected:kinetic_bridge",
        "kinetic bridge (2 brass casing + 1 clutch + 2 shaft)",
        ("create_reborn:brass_casing", "create_reborn:clutch", "create_reborn:shaft"),
        top=108,
    )

    setup([("create_reborn:gearbox", 1), ("create_reborn:large_cogwheel", 1)])
    place("create_reborn:gearbox", [GRID["mm"]])
    place("create_reborn:large_cogwheel", [GRID["tm"]])
    take(
        "createconnected:parallel_gearbox",
        "parallel gearbox (gearbox + large cogwheel)",
        ("create_reborn:gearbox", "create_reborn:large_cogwheel"),
        top=108,
    )

    # The control: stone where the gearbox goes must leave the result empty.
    setup([("minecraft:stone", 1), ("create_reborn:shaft", 4)])
    place("minecraft:stone", [GRID["mm"]])
    place("create_reborn:shaft", [GRID["tm"], GRID["ml"], GRID["mr"], GRID["bm"]])
    got = result()
    print(f"  control (stone in the gearbox cell): result {json.dumps(got)}", flush=True)
    if got is not None:
        raise SystemExit(f"FAIL: the control crafted {got}")
    close()

    setup([("create_reborn:gearbox", 1), ("create_reborn:shaft", 4)])
    place("create_reborn:gearbox", [GRID["mm"]])
    place("create_reborn:shaft", [GRID["tm"], GRID["ml"], GRID["mr"], GRID["bm"]])
    take(
        "createconnected:cross_connector",
        "cross connector (1 gearbox + 4 shaft)",
        ("create_reborn:gearbox", "create_reborn:shaft"),
        top=108,
    )
    close()
    # The table legs cleared the inventory; the e2e's placement legs still need
    # the crafted crank wheel (placed at 5,100,50 and looted later).
    run("give", "createconnected:crank_wheel", "1")
    wait(3)
    print("craft PASS: crank wheels, both clutch conversions and gearbox derivatives crafted, ingredients consumed", flush=True)


if __name__ == "__main__":
    main()
