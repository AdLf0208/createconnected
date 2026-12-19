#!/usr/bin/env python3
"""Craft both crank-wheel recipes in the player's own 2x2 grid.

Called by tools/e2e.sh with the open game's control socket and the ctl
binary, with the player in survival (the creative inventory has no crafting
grid). The grid is the inventory screen's (100-103, result 200), so no
crafting table, block interaction or chunk race is involved:

  create_reborn:hand_crank + create_reborn:cogwheel       -> crank_wheel
  create_reborn:hand_crank + create_reborn:large_cogwheel -> large_crank_wheel

Each result is asserted in slot 200 (id and count 1), taken into a hotbar
slot (the placement legs below use it as an item), and every ingredient is
asserted consumed. The parent items come from the create_reborn content root
the e2e stages; the ids are create_reborn's, never upstream create:.
"""
import json
import subprocess
import sys


def main():
    # Line-buffered so a killed process still leaves its last lines in the
    # hosted log (a piped stdout is block-buffered by default).
    sys.stdout.reconfigure(line_buffering=True)
    sys.stderr.reconfigure(line_buffering=True)
    sock, ctl = sys.argv[1], sys.argv[2]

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
            stack = [s for s in slots() if s["slot"] == 200]
            if stack and stack[0].get("item"):
                return stack[0]
            wait(5)
        return None

    def empty_hotbar_slot():
        for slot in slots():
            if slot["slot"] < 9 and not slot.get("item"):
                return slot["slot"]
        raise SystemExit("no empty hotbar slot for the crafted result")

    def grid():
        return {
            s["slot"]: s.get("item")
            for s in slots()
            if 100 <= s["slot"] <= 103 and s.get("item")
        }

    def take(want, label, ingredients):
        got = result()
        print(f"{label} -> {json.dumps(got)} (grid {json.dumps(grid())})", flush=True)
        if not got or got.get("item") != want or got.get("count") != 1:
            print(f"FAIL: expected 1 {want} in result slot, got {got}", file=sys.stderr)
            raise SystemExit(1)
        run("click-slot", "200")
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
    close()
    print("craft PASS: both crank wheels crafted, ingredients consumed", flush=True)


if __name__ == "__main__":
    main()
