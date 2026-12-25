#!/usr/bin/env bash
# In-game check for the Create: Connected shear pin (slices 1-2).
#
# Layout at y=100 in The End (no ambient spawns). Parent blocks come from the
# landed create_reborn content folder, loaded with --dev-mod (its .hmod file
# does not register as a dev content root — measured in slice 1); the pin glue reads
# their live speed classes (parent code is not compiled into this game, so
# the neighbour states are placed directly and the pin must mirror them):
#   (0,100,0) create_reborn:shaft[axis=x,speed=fwd]     -- parent neighbour
#   (1,100,0) createconnected:shear_pin[axis=x]         -- mirrors fwd from -x
#   (2,100,5) create_reborn:cogwheel[axis=x,speed=rev]  -- parent neighbour
#   (1,100,5) createconnected:shear_pin[axis=x]         -- mirrors rev from +x
#   (2,100,10) create_reborn:shaft[axis=z,speed=fwd]    -- perpendicular control
#   (1,100,10) createconnected:shear_pin[axis=x]        -- must stay stop
#   (10,100,0) createconnected:shear_pin[axis=x,speed=fwd] -- disconnected control:
#             no neighbours, the solver must drain it to stop
#
# Slice 2 binds the parent's whole landed kinetic set (row per family):
#   (0,100,20) create_reborn:gearbox[axis=x,speed=rev]  -- axial node
#   (1,100,20) createconnected:shear_pin[axis=x]        -- mirrors rev
#   (0,100,25) create_reborn:clutch[axis=x,powered=false,speed=fwd] -- axial node
#   (1,100,25) createconnected:shear_pin[axis=x]        -- mirrors fwd
#   (2,100,30) create_reborn:speedometer[facing=west,axis_along_first=false,speed=rev]
#   (1,100,30) createconnected:shear_pin[axis=x]        -- mirrors rev (west = x)
#   (0,100,35) create_reborn:belt[axis=x,speed=fwd]     -- belt run carries speed along x
#   (1,100,35) createconnected:shear_pin[axis=x]        -- mirrors fwd at the run's end
#   (0,100,40) create_reborn:large_water_wheel[axis=x,extension=true,speed=fwd]
#                                                       -- 3x3 frame filler, not a kinetic node
#   (1,100,40) createconnected:shear_pin[axis=x]        -- must stay stop
#
# Slice 8 binds the parent's machine kinetics (landed after slice 2):
#   (0,100,12) create_reborn:mechanical_saw[facing=east,speed=fwd] -- facing node
#   (1,100,12) createconnected:shear_pin[axis=x]        -- mirrors fwd; /ccp exact
#   (0,100,15) create_reborn:crushing_wheel[axis=x,speed=rev] -- axial node
#   (1,100,15) createconnected:shear_pin[axis=x]        -- mirrors rev
#   (4,100,12) create_reborn:millstone[speed=fwd]       -- fixed y axis, no axis property
#   (4,101,12) createconnected:shear_pin[axis=y]        -- mirrors fwd from below
#
# Slice 9 adds the gearbox derivatives as kinetic junctions:
#   (0,100,70) create_reborn:shaft[axis=x,speed=fwd] + (1,100,70) cross_connector[axis=y]
#              -> (2,100,70) pin mirrors fwd; the axis-face pin at (1,101,70) stays
#              stop although a shaft sits below (the cross isolates its axis)
#   parallel_gearbox[axis=y] relays inverted (pin rev) and has no shaft on its axis
#   six_way_gearbox[axis=y] relays inverted on the side face AND on its axis face
#   kinetic_bridge[facing=east] makes its destination at (2,100,85); the pair
#              forwards a pin at (3,100,85) fwd and the side pin stays stop;
#              removing either half removes the other
#   tools/craft_check.py also crafts all four gearbox-derivative recipes in a
#              real crafting table (3x3) from the parent items and asserts
#              every ingredient consumed
#
# Slice 10 makes the gearbox relay lateral: a six-way relays between ANY two
# of its six faces, not only the opposite pair.
#   (0,100,92) shaft[axis=x,speed=fwd] + (1,100,92) six_way_gearbox[axis=y]
#              -> (1,100,93) pin[axis=z] reads rev (south in, west out)
#   (0,100,95) shaft + (1,100,95) six-way -> (2,100,95) pin[axis=x] reads rev
#              (the straight case, same sign)
#   flipping both sources to rev flips both pins to fwd
#   /ccp speed 1 100 93 replies exactly rpm=-32 class=rev
#
# Slice 11 adds the encased cross connector variants (upstream EncasableBlock):
#   (1,100,72) cross_connector[axis=y] between a fwd shaft and a pin; a casing
#              click (andesite, then brass on the 74 rig) reads
#              andesite/brass_encased_cross_connector[axis=y], the casing stack
#              falls by one, the pin forwards the same class and the axis-face
#              pin stays stop; the encased loot drops the plain cross; a sneak
#              wrench click strips the casing back to cross_connector[axis=y].
#
# Slice 12 adds the wrench's own block rotation (upstream IWrenchable on the
# cross connector, inherited by the encased variant):
#   (1,100,76) cross_connector[axis=y] over a y shaft and under a pin -- the
#              cross isolates its axis, so the pin stays stop; a non-sneak
#              wrench click on the east face turns the axis to z and the same
#              pin now reads the shaft fwd; a second click turns it back to y
#              and the pin drains; a stick click on the same rig turns nothing.
#   (1,100,78) encased cross: the wrench turns it (id kept, axis y -> z) and a
#              sneak wrench still strips the casing (axis kept).
#
# Slice 13 adds the sneak-wrench dismantle of the plain cross (upstream
# IWrenchable.onSneakWrenched):
#   (1,100,76) cross_connector[axis=y]: in survival the same wrench click
#              without sneaking turns the axis (slice 12) while a sneak click
#              destroys the block and puts its drop in the inventory;
#   (1,100,84) creative: the sneak click still removes it but drops nothing.
#
# Slice 15 adds the wrench turn on the gearbox derivatives (upstream IRotate
# extends IWrenchable, so RotatedPillarKineticBlock inherits the AXIS turn):
#   parallel_gearbox[axis=y] at (5,100,32): while the axis is y the pin above
#              sits on the axis face and stays stop; an east wrench click turns
#              it to axis=z and that pin relays the west shaft inverted; a
#              second click turns it back and the pin drains; an own-axis click
#              and a stick click change nothing; six_way_gearbox[axis=z]
#              clicked up reads axis=x.
#
# Slice 3 adds the crank family (player-driven kinetic sources):
#   tools/craft_check.py  crafts both wheels in a real table from the parent
#                         hand_crank + cogwheel/large_cogwheel, asserts the
#                         result and that the ingredients were consumed
#   (5,100,50) crafted crank_wheel placed as an item, read back, looted later
#   (0,100,50) crank_wheel[axis=x] beside (1,100,50) shear_pin
#   (0,100,55) un-clicked control crank beside (1,100,55) pin -- stays stop
#   (10,100,50) large_crank_wheel[axis=x] beside (9,100,50) pin
#             -- ctl interact turns a wheel; the pin mirrors fwd and /ccp
#                answers rpm=32; 100-tick window expiry drains both to stop
#
# Every readback is the parsed `ctl block` state, quoted verbatim. The native
# `/ccp speed` readout is asserted from the chat events. Removing the fwd
# shaft must drain pin A back to stop (the pin is solved from the world, not
# remembered). The survival-break loot leg asserts exactly one shear pin.
#
# The handle side (facing) is carried in slice 5: a crank placed against a
# block's east face reads [axis=x,facing=east], the same item placed on the
# floor reads [axis=y,facing=up], and the turned-crank pin still answers
# rpm=32 class=fwd through /ccp speed.
#
# Slice 6 adds the preferred facing axis: beside create_reborn:cogwheel[axis=y],
# a crank clicked on its east face reads [axis=y,facing=up] (the look is west,
# the handle side is the direction on y opposite it); the same click against
# plain stone reads axis=x facing=east, and --sneak keeps the clicked face.
#
# Slice 7 adds the crank wheels' waterlogged state (upstream
# SimpleWaterloggedBlock): a wheel placed into water reads waterlogged=true and
# the same item on dry ground reads false; an empty bucket drains it into a
# water bucket and a water bucket fills a dry one; removing a waterlogged wheel
# leaves its water behind. The water source is boxed in stone so it cannot
# flow onto the dry control.
#
#   tools/e2e.sh             # GAME=<launcher-built game> CTL=<horizon-ctl>
#   SELFTEST=1 tools/e2e.sh  # inverts the pin-A assertion: MUST exit 1 naming
#                            # the observed fwd state.
#   EXPECT_MOD=0 tools/e2e.sh  # control leg on the unmodded game: the pin id
#                            # must be unknown and /ccp must not answer.
#
# Hosted (Tier G) has no sibling port trees: when PARENT_DIR is absent the
# parent port is cloned from its author repo (test branch first, then main)
# into the run's scratch home and its commit is recorded in the log. A local
# run has the parent on disk and never clones.
#
# Screenshots are taken inside this same run (--offscreen), after the parsed
# assertions pass; the caller read-opens them and records verdict + sha256,
# then deletes the PNGs (they never ship).
set -uo pipefail

SELFTEST=${SELFTEST:-0}
EXPECT_MOD=${EXPECT_MOD:-1}

# Port root: the port directory locally, the repo checkout hosted.
HERE=$(cd "$(dirname "$0")/.." && pwd)
PARENT_DIR=${PARENT_DIR:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/create_reborn}
GAME=${GAME:-$HOME/.cache/horizon-e2e/ee172b7/createconnected/horizon-client}
CTL=${CTL:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/_shared/bin/horizon-ee172b7/horizon-ctl}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.4.1}}
SOCK=${SOCK:-/tmp/opencode/ccp-e2e.sock}
SHOT_DIR=${SHOT_DIR:-}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL"; echo "EXIT:1"; exit 1; }
[ -x "$GAME" ] || { echo "missing game: $GAME"; echo "EXIT:1"; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES"; echo "EXIT:1"; exit 1; }

SCRATCH=$(mktemp -d /tmp/opencode/ccp-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")"
rm -f "$SOCK"
[ -n "$SHOT_DIR" ] || SHOT_DIR=$SCRATCH/shots
mkdir -p "$SHOT_DIR"

ctl() { "$CTL" --socket "$SOCK" "$@"; }

cleanup() {
    rc=$?
    ctl quit >/dev/null 2>&1 || true
    rm -rf "$SCRATCH" 2>/dev/null || true
    echo "EXIT:$rc"
}
trap cleanup EXIT

fail() {
    echo "FAIL: $*" >&2
    ctl logs --lines 120 >&2 2>/dev/null || true
    exit 1
}

# Parent content: the local sibling port when present (development/vision
# runs), otherwise the author repo at run time (hosted runners have no
# sibling port trees). The commit is recorded so evidence names what ran.
if [ ! -d "$PARENT_DIR/data" ]; then
    PARENT_REPO=${PARENT_REPO:-https://github.com/AdLf0208/create_reborn.git}
    PARENT_REF=${PARENT_REF:-test/github-actions-create_reborn}
    echo "parent: no sibling tree at $PARENT_DIR; cloning $PARENT_REPO"
    if git clone --depth 1 --quiet --branch "$PARENT_REF" "$PARENT_REPO" "$SCRATCH/parent" 2>/dev/null; then
        echo "parent: cloned $PARENT_REF"
    else
        git clone --depth 1 --quiet "$PARENT_REPO" "$SCRATCH/parent" \
            || fail "cannot clone the parent port from $PARENT_REPO"
        echo "parent: cloned main ($PARENT_REF unavailable)"
    fi
    PARENT_DIR=$SCRATCH/parent
    echo "parent: commit $(git -C "$PARENT_DIR" rev-parse HEAD)"
fi

state_at() { ctl block "$1" "$2" "$3" | jq -r '.state // empty'; }
block_at() { ctl block "$1" "$2" "$3" | jq -r '.block // empty'; }

expect_state() { # x y z expected-state-substring label
    local state
    state=$(state_at "$1" "$2" "$3")
    case "$state" in
        *"$4"*)
            echo "OK $5: $state" ;;
        *)
            fail "expected state at $1,$2,$3 to contain '$4' ($5), got: '$state'" ;;
    esac
}

select_held() { # item: give lands a tick later, so retry until it is in hand
    local item=$1 held="" i
    for i in 1 2 3 4 5; do
        ctl select "$item" >/dev/null 2>&1 || true
        held=$(ctl status | jq -r '.held.item // empty')
        [ "$held" = "$item" ] && return 0
        ctl wait 5 >/dev/null
    done
    echo "select_held: '$item' never reached the hand (held='${held:-}')" >&2
    return 1
}

setblock() { # args...
    ctl command "execute in minecraft:the_end run setblock $*" >/dev/null
}

# Chat sequence marker: a reply is read only from events after the command.
SEQ_FILE=$SCRATCH/chat.seq
chat_seq() { local n; n=$(cat "$SEQ_FILE" 2>/dev/null || true); printf '%s' "${n:-0}"; }
note_seq() {
    ctl events 2>/dev/null | jq -r '.seq // .events[-1].seq // 0' >"$SEQ_FILE" 2>/dev/null || echo 0 >"$SEQ_FILE"
}
ask() { # ask NEEDLE COMMAND... -> chat text after the marker, polled
    local needle=$1; shift
    local before got i
    before=$(chat_seq)
    ctl chat "/$*" >/dev/null 2>&1 || true
    got=""
    for i in $(seq 1 20); do
        ctl wait 3 >/dev/null 2>&1 || true
        got=$(ctl events --since "$before" 2>/dev/null | jq -r '[.events[]? | select(.event == "chat") | .text] | join(" / ")' 2>/dev/null || true)
        case "$got" in
            *"$needle"*) break ;;
        esac
    done
    printf '%s' "$got"
}

cd "$SCRATCH"

echo "== launch (world CreateConnectedE2E, expect_mod=$EXPECT_MOD selftest=$SELFTEST) =="
# Parent content root: the landed create_reborn data/assets under a plain
# content manifest (read-only copy into scratch; the parent port is never
# written). Its .hmod file and its native folder both fail to register as a
# dev content root in a game that does not compile the parent in — measured
# in slice 1 ("Unknown block type 'create_reborn:shaft'").
PARENT_ROOT=$SCRATCH/parent-content
mkdir -p "$PARENT_ROOT"
cp -r "$PARENT_DIR/data" "$PARENT_DIR/assets" "$PARENT_ROOT/"
cat > "$PARENT_ROOT/horizon-mod.toml" <<'TOML'
id = "create_reborn"
name = "Create Reborn (parent content for createconnected e2e)"
version = "0.1.0"
description = "Parent content root staged read-only from the create_reborn port for the createconnected e2e."
authors = ["AdLf0208"]
api = "0.2"
side = "both"
capabilities = ["registries"]
TOML
ctl launch --game "$GAME" --world CreateConnectedE2E --seed 20261216 --creative --offscreen --wait \
    --resources "$RES" --dev-mod "$PARENT_ROOT" >/dev/null || fail "launch failed"
ctl wait-ready 120 >/dev/null || fail "world never became ready"
note_seq

ctl command "execute in minecraft:the_end run tp @s 0.5 100.0 0.5" >/dev/null
ctl wait 20 >/dev/null
# The y=99 stone floor: a fill can land before the chunks load ("That position
# is not loaded" — measured slice 1; on run 51472205941 both fills were refused
# and the crank placements at 5,100,59 later failed with no solid neighbour
# because the floor was missing). Retry the fill after the player is in the End
# until the floor reads back as stone where the rigs sit, and fail loudly if it
# never lands instead of letting a later placement fail with a confusing aim
# error.
floor_ok=0
for i in 1 2 3 4 5 6 7 8; do
    ctl command "execute in minecraft:the_end run fill -12 99 -6 14 99 97 minecraft:stone" >/dev/null
    ctl wait 10 >/dev/null
    if [ "$(block_at 0 99 0)" = "minecraft:stone" ] && [ "$(block_at 10 99 60)" = "minecraft:stone" ]; then
        floor_ok=1
        echo "floor: y=99 stone read back on fill attempt $i"
        break
    fi
done
[ "$floor_ok" = 1 ] || fail "the y=99 stone floor never landed (fill refused: positions not loaded)"
# The ender dragon breaks non-immune blocks it flies through
# (game/mobs/dragon/walls.rs honours the mob_griefing rule): on run 51025568902
# it emptied a cross connector three seconds after its setblock. Griefing off
# keeps the dragon flying (frames unchanged) and every rig intact. The rule id
# is snake_case at this pin and `ctl command` answers ok even when a rule is
# refused (AGENTS.md), so the value is read back.
ctl command "gamerule mob_griefing false" >/dev/null
ctl wait 2 >/dev/null
grief_reply=$(ctl command "gamerule mob_griefing" 2>&1); echo "mob_griefing: '$grief_reply'"
case "$grief_reply" in
    *false*) ;;
    *) fail "mob_griefing did not turn off: $grief_reply" ;;
esac
# The ender dragon kills a survival player: run 51605074607 died at the pin-B
# loot break ("the player died ... killed by Ender Dragon using magic"). Other
# End harnesses kill it at launch; verify via the ctl entities type filter that
# none remains before any survival leg runs.
ctl command "kill @e[type=minecraft:ender_dragon]" >/dev/null
ctl wait 10 >/dev/null
dragons_left=$(ctl entities 256 minecraft:ender_dragon 2>/dev/null | jq -r '.entities | length' 2>/dev/null || echo -1)
echo "ender dragons left after kill: $dragons_left"
[ "$dragons_left" = 0 ] || fail "the ender dragon survived the kill command ($dragons_left left)"

if [ "$EXPECT_MOD" = 0 ]; then
    # Control leg on the unmodded game: our id must not exist.
    setblock "1 100 0 createconnected:shear_pin[axis=x,speed=stop]"
    ctl wait 10 >/dev/null
    got_block=$(block_at 1 100 0)
    echo "control block at 1,100,0: '$got_block'"
    case "$got_block" in
        createconnected:*) fail "control game unexpectedly knows createconnected ids" ;;
    esac
    reply=$(ask "ccp_speed" "ccp speed 1 100 0")
    echo "control /ccp reply: '$reply'"
    case "$reply" in
        *ccp_speed*) fail "control game answered /ccp speed" ;;
    esac
    echo "PASS (control): createconnected ids unknown, /ccp silent"
    exit 0
fi

# Unknown-id refusal inside the modded game (a typo id must not silently land).
setblock "0 100 15 createconnected:nope[axis=x]"
ctl wait 5 >/dev/null
got_block=$(block_at 0 100 15)
echo "unknown-id block at 0,100,15: '$got_block'"
case "$got_block" in
    createconnected:nope*) fail "unknown id createconnected:nope was accepted" ;;
esac

echo "== slice 7: the crank wheels' waterlogged state =="
# The water source at 5,100,45 is boxed in stone so it cannot flow onto the
# dry control at 2,100,45; the wheel itself replaces the water on placement.
setblock "4 100 45 minecraft:stone"
setblock "6 100 45 minecraft:stone"
setblock "5 100 44 minecraft:stone"
setblock "5 100 46 minecraft:stone"
setblock "5 100 45 minecraft:water"
ctl give createconnected:crank_wheel 1 >/dev/null
ctl command "execute in minecraft:the_end run tp @s 4.5 101.0 45.5" >/dev/null
ctl wait 10 >/dev/null
place_reply=$(ctl place 5 100 45 --item createconnected:crank_wheel 2>&1)
echo "place crank into water at 5,100,45: '$place_reply'"
ctl wait 10 >/dev/null
if [ "$SELFTEST" = 1 ]; then
    expect_state 5 100 45 'waterlogged=false' "SELFTEST inverted waterlogged placement (selftest, must fail)"
else
    expect_state 5 100 45 'waterlogged=true' "placed into water starts waterlogged"
fi
# Dry control: the same item on the floor holds no water.
# Dry control: the same item on the floor holds no water. Box it in stone like
# the water case above, so the aim does not depend on incidental geometry
# (run 51435437964 could not find a visible face here).
setblock "1 100 45 minecraft:stone"
setblock "3 100 45 minecraft:stone"
setblock "2 100 44 minecraft:stone"
setblock "2 100 46 minecraft:stone"
ctl command "execute in minecraft:the_end run tp @s 1.5 101.0 45.5" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 2 100 45 --item createconnected:crank_wheel 2>&1)
echo "place crank on dry ground at 2,100,45: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 2 100 45 'waterlogged=false' "dry placement holds no water"
# An empty bucket drains the waterlogged wheel and becomes a water bucket.
# The bucket pair runs in survival: the engine's creative path keeps the held
# bucket (ItemUtils.createFilledResult with infinite materials) and never
# consumes the poured bucket, so consumption is only observable here. A floor
# goes under the fill teleport so the player stands in survival. A cleared
# inventory with one given bucket puts it in hotbar slot 1, selected by slot
# number (give lands next tick, so the wait comes first); every reply and
# inventory count is echoed so a failure names what the click did.
ctl command "gamemode survival" >/dev/null 2>&1 || true
setblock "1 100 45 minecraft:stone"
ctl command "clear @s" >/dev/null
ctl give minecraft:bucket 1 >/dev/null
ctl wait 10 >/dev/null
echo "inventory before the drain: $(ctl inventory | jq -c '.counts')"
ctl select 1 >/dev/null
ctl command "execute in minecraft:the_end run tp @s 4.5 101.0 45.5" >/dev/null
ctl look-at-block 5 100 45 >/dev/null 2>&1 || true
drain_reply=$(ctl interact 5 100 45 2>&1); echo "drain interact reply: '$drain_reply'"
ctl wait 10 >/dev/null
expect_state 5 100 45 'waterlogged=false' "empty bucket drained the wheel"
echo "inventory after the drain: $(ctl inventory | jq -c '.counts')"
inv_water=$(ctl inventory | jq -r '.counts["minecraft:water_bucket"] // 0')
echo "water buckets after the drain: $inv_water"
[ "$inv_water" = "1" ] || fail "expected the drained water as one water bucket, got $inv_water"
# A water bucket fills the dry wheel and empties itself.
select_held minecraft:water_bucket || fail "could not hold the drained water bucket"
ctl command "execute in minecraft:the_end run tp @s 1.5 101.0 45.5" >/dev/null
ctl look-at-block 2 100 45 >/dev/null 2>&1 || true
fill_reply=$(ctl interact 2 100 45 2>&1); echo "fill interact reply: '$fill_reply'"
ctl wait 10 >/dev/null
expect_state 2 100 45 'waterlogged=true' "water bucket filled the dry wheel"
echo "inventory after the fill: $(ctl inventory | jq -c '.counts')"
inv_water=$(ctl inventory | jq -r '.counts["minecraft:water_bucket"] // 0')
echo "water buckets after the fill: $inv_water"
[ "$inv_water" = "0" ] || fail "expected the water bucket to empty into the wheel, $inv_water left"
# Removing a waterlogged wheel leaves its water behind. This is a real player
# break, not an absolute /setblock: the admin write replaces the block outright
# at this pin, while the removal path asks the block's removal replacement
# (Level.remove_block -> adjust_remove_block), which is water for a waterlogged
# state.
ctl give minecraft:iron_pickaxe 1 >/dev/null
ctl wait 10 >/dev/null
select_held minecraft:iron_pickaxe || fail "could not hold the pickaxe for the waterlogged removal"
ctl command "execute in minecraft:the_end run tp @s 1.5 101.0 45.5" >/dev/null
ctl look-at-block 2 100 45 >/dev/null 2>&1 || true
rm_reply=$(ctl break 2 100 45); echo "waterlogged wheel break reply: '$rm_reply'"
ctl wait 10 >/dev/null
expect_state 2 100 45 'minecraft:water' "a removed waterlogged wheel leaves water"
setblock "2 100 45 minecraft:air"
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== the handle side: placement derives axis + facing =="
ctl give createconnected:crank_wheel 1 >/dev/null
# Slice 6: a neighbouring cogwheel whose rotation axis differs from the side it
# sits on prefers that axis (upstream getPreferredFacing), and the handle side
# takes the sign opposite the nearest look direction. Clicking the east face of
# a cogwheel[axis=y] from 6.5/101/60.5 with yaw 90 (looking west), so on
# preferred axis y the handle side is up. The sneak row bypasses the preference
# and answers the clicked face instead: same geometry, only the modifier differs.
setblock "4 101 60 create_reborn:cogwheel[axis=y,speed=stop]"
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 60.5 90 0" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 5 101 60 --item createconnected:crank_wheel 2>&1)
echo "place crank at 5,101,60 beside cogwheel[axis=y]: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 4 101 60 'create_reborn:cogwheel[axis=y' "cogwheel support placed"
if [ "$SELFTEST" = 1 ]; then
    expect_state 5 101 60 'createconnected:crank_wheel[axis=y,facing=down,speed=stop' "SELFTEST inverted preferred facing (selftest, must fail)"
else
    expect_state 5 101 60 'createconnected:crank_wheel[axis=y,facing=up,speed=stop' "cogwheel neighbour prefers axis=y, handle up"
fi
setblock "4 101 62 create_reborn:cogwheel[axis=y,speed=stop]"
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 62.5" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 5 101 62 --sneak --item createconnected:crank_wheel 2>&1)
echo "place crank at 5,101,62 beside cogwheel[axis=y] while sneaking: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 5 101 62 'createconnected:crank_wheel[axis=x,facing=east,speed=stop' "sneaking keeps the clicked face"
# The place action clicks the first solid neighbour in down/up/north/south/west/
# east order. Against the stone at 4,101,58 it clicks that block's east face,
# so the wheel must read axis=x with handle side facing=east; on the floor it
# clicks the top face and must read axis=y facing=up. Same item, one face
# apart: a constant answer fails one of the two.
setblock "4 101 58 minecraft:stone"
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 58.5" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 5 101 58 --item createconnected:crank_wheel 2>&1)
echo "place crank at 5,101,58 against the stone east face: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 4 101 58 'minecraft:stone' "placement support placed"
if [ "$SELFTEST" = 1 ]; then
    expect_state 5 101 58 'createconnected:crank_wheel[axis=x,facing=west,speed=stop' "SELFTEST inverted crank facing (selftest, must fail)"
else
    expect_state 5 101 58 'createconnected:crank_wheel[axis=x,facing=east,speed=stop' "crank against the east face reads axis=x facing=east"
fi
place_reply=$(ctl place 5 100 59 --item createconnected:crank_wheel 2>&1)
echo "place crank at 5,100,59 on the floor: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 5 100 59 'createconnected:crank_wheel[axis=y,facing=up,speed=stop' "crank on the floor reads axis=y facing=up"

echo "== the pin layout: place parents, pins, controls =="
setblock "0 100 0 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 0 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 100 5 createconnected:shear_pin[axis=x,speed=stop]"
setblock "2 100 5 create_reborn:cogwheel[axis=x,speed=rev]"
setblock "1 100 10 createconnected:shear_pin[axis=x,speed=stop]"
setblock "2 100 10 create_reborn:shaft[axis=z,speed=fwd]"
setblock "10 100 0 createconnected:shear_pin[axis=x,speed=fwd]"
echo "== slice 2: the rest of the parent's landed kinetic set =="
setblock "0 100 20 create_reborn:gearbox[axis=x,speed=rev]"
setblock "1 100 20 createconnected:shear_pin[axis=x,speed=stop]"
setblock "0 100 25 create_reborn:clutch[axis=x,powered=false,speed=fwd]"
setblock "1 100 25 createconnected:shear_pin[axis=x,speed=stop]"
setblock "2 100 30 create_reborn:speedometer[facing=west,axis_along_first=false,speed=rev]"
setblock "1 100 30 createconnected:shear_pin[axis=x,speed=stop]"
setblock "0 100 35 create_reborn:belt[axis=x,speed=fwd]"
setblock "1 100 35 createconnected:shear_pin[axis=x,speed=stop]"
setblock "0 100 40 create_reborn:large_water_wheel[axis=x,extension=true,speed=fwd]"
setblock "1 100 40 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 60 >/dev/null

echo "== parsed pin states after the solver ticks =="
if [ "$SELFTEST" = 1 ]; then
    expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=rev]' "SELFTEST inverted pin A (selftest, must fail)"
else
    expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=fwd' "pin A mirrors fwd shaft on -x"
fi
expect_state 1 100 5 'createconnected:shear_pin[axis=x,speed=rev]' "pin B mirrors rev cogwheel on +x"
expect_state 1 100 10 'createconnected:shear_pin[axis=x,speed=stop' "perpendicular control stays stop"
expect_state 10 100 0 'createconnected:shear_pin[axis=x,speed=stop' "disconnected control drained to stop"

echo "== slice 2: the parent's whole landed kinetic set"
# The control blocks are asserted present first: a setblock that silently
# failed would leave the pin stopped and make a "must stay stop" check vacuous.
expect_state 0 100 20 'create_reborn:gearbox[axis=x' "gearbox placed"
expect_state 0 100 25 'create_reborn:clutch[axis=x' "clutch placed"
expect_state 2 100 30 'create_reborn:speedometer' "speedometer placed"
expect_state 0 100 35 'create_reborn:belt[axis=x' "belt placed"
expect_state 0 100 40 'create_reborn:large_water_wheel[axis=x,extension=true' "water wheel filler placed"
expect_state 1 100 20 'createconnected:shear_pin[axis=x,speed=rev]' "pin mirrors rev gearbox on -x"
expect_state 1 100 25 'createconnected:shear_pin[axis=x,speed=fwd' "pin mirrors fwd clutch on -x"
expect_state 1 100 30 'createconnected:shear_pin[axis=x,speed=rev]' "pin mirrors rev speedometer (west = x) on +x"
expect_state 1 100 35 'createconnected:shear_pin[axis=x,speed=fwd' "pin mirrors fwd belt run at its end"
expect_state 1 100 40 'createconnected:shear_pin[axis=x,speed=stop' "water wheel filler is not a kinetic node"

echo "== slice 8: the parent's machine kinetics (saw, crushing wheel, millstone) =="
# The machines landed after slice 2. The saw is driven from its back along
# facing (east = x), the crushing wheel is driven along its axis, and the
# millstone turns around y with no axis property, so its pin sits above it.
setblock "0 100 12 create_reborn:mechanical_saw[facing=east,speed=fwd]"
setblock "1 100 12 createconnected:shear_pin[axis=x,speed=stop]"
setblock "0 100 15 create_reborn:crushing_wheel[axis=x,speed=rev]"
setblock "1 100 15 createconnected:shear_pin[axis=x,speed=stop]"
setblock "4 100 12 create_reborn:millstone[speed=fwd]"
setblock "4 101 12 createconnected:shear_pin[axis=y,speed=stop]"
ctl wait 60 >/dev/null
# The drivers are asserted present first: a setblock that silently failed
# would leave the pin stopped and make a mirror check vacuous.
expect_state 0 100 12 'create_reborn:mechanical_saw' "mechanical saw placed"
expect_state 0 100 15 'create_reborn:crushing_wheel[axis=x' "crushing wheel placed"
expect_state 4 100 12 'create_reborn:millstone' "millstone placed"
expect_state 1 100 12 'createconnected:shear_pin[axis=x,speed=fwd' "pin mirrors the saw (east = x)"
expect_state 1 100 15 'createconnected:shear_pin[axis=x,speed=rev' "pin mirrors the crushing wheel along x"
expect_state 4 101 12 'createconnected:shear_pin[axis=y,speed=fwd' "pin above the millstone mirrors y"
note_seq
reply=$(ask "ccp_speed" "ccp speed 1 100 12")
echo "ccp saw reply: '$reply'"
case "$reply" in
    *"ccp_speed createconnected:shear_pin at 1 100 12 rpm=32 class=fwd"*) echo "OK readout saw" ;;
    *) fail "expected exact saw readout rpm=32 class=fwd, got: '$reply'" ;;
esac

echo "== slice 9: the gearbox derivatives (cross, parallel, six-way, bridge) =="
# Every junction forwards a pin's connection to a kinetic block on its far
# side; each mirror assertion is paired with a control that a constant answer
# would fail: the cross and the parallel gearbox isolate their own axis face
# (a shaft sits right there), and the six-way relays it (rev inverted to fwd).
setblock "0 100 70 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 70 createconnected:cross_connector[axis=y]"
setblock "2 100 70 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 99 70 create_reborn:shaft[axis=y,speed=fwd]"
setblock "1 101 70 createconnected:shear_pin[axis=y,speed=stop]"
setblock "0 100 75 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 75 createconnected:parallel_gearbox[axis=y]"
setblock "2 100 75 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 99 75 create_reborn:shaft[axis=y,speed=fwd]"
setblock "1 101 75 createconnected:shear_pin[axis=y,speed=stop]"
setblock "0 100 80 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 80 createconnected:six_way_gearbox[axis=y]"
setblock "2 100 80 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 99 80 create_reborn:shaft[axis=y,speed=rev]"
setblock "1 101 80 createconnected:shear_pin[axis=y,speed=stop]"
setblock "0 100 85 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 85 createconnected:kinetic_bridge[facing=east]"
setblock "3 100 85 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 101 85 createconnected:shear_pin[axis=y,speed=stop]"
ctl wait 60 >/dev/null

echo "== slice 9: parsed junction states =="
expect_state 0 100 70 'create_reborn:shaft[axis=x,speed=fwd' "cross driver placed"
expect_state 1 100 70 'createconnected:cross_connector[axis=y]' "cross connector placed"
expect_state 2 100 70 'createconnected:shear_pin[axis=x,speed=fwd' "the cross forwards its perpendicular through"
expect_state 1 101 70 'createconnected:shear_pin[axis=y,speed=stop' "the cross isolates its axis face (a shaft sits below)"
expect_state 2 100 75 'createconnected:shear_pin[axis=x,speed=rev' "the parallel gearbox relays inverted"
expect_state 1 101 75 'createconnected:shear_pin[axis=y,speed=stop' "the parallel gearbox has no shaft on its axis"
expect_state 2 100 80 'createconnected:shear_pin[axis=x,speed=rev' "the six-way gearbox relays inverted"
expect_state 1 101 80 'createconnected:shear_pin[axis=y,speed=fwd' "the six-way relays its axis face too (rev inverted)"
expect_state 2 100 85 'createconnected:kinetic_bridge_destination[facing=east]' "the bridge made its destination"
expect_state 3 100 85 'createconnected:shear_pin[axis=x,speed=fwd' "the bridge pair forwards fwd"
expect_state 1 101 85 'createconnected:shear_pin[axis=y,speed=stop' "the bridge does not relay sideways"
note_seq
reply=$(ask "ccp_speed" "ccp speed 2 100 70")
echo "ccp cross reply: '$reply'"
case "$reply" in
    *"ccp_speed createconnected:shear_pin at 2 100 70 rpm=32 class=fwd"*) echo "OK readout cross" ;;
    *) fail "expected exact cross readout rpm=32 class=fwd, got: '$reply'" ;;
esac
# The pair goes when either half goes: the source's removal settles the
# destination, and breaking the destination takes the source with it.
setblock "1 100 85 minecraft:air"
ctl wait 60 >/dev/null
expect_state 2 100 85 'minecraft:air' "the destination went with the source"
expect_state 3 100 85 'createconnected:shear_pin[axis=x,speed=stop' "the pin drains after the bridge"
setblock "1 100 90 createconnected:kinetic_bridge[facing=east]"
ctl wait 30 >/dev/null
expect_state 2 100 90 'createconnected:kinetic_bridge_destination[facing=east]' "a second bridge made its destination"
ctl command "execute in minecraft:the_end run tp @s 2.5 100.0 89.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 2 100 90 >/dev/null 2>&1 || true
ctl break 2 100 90 >/dev/null 2>&1 || true
ctl wait 30 >/dev/null
expect_state 1 100 90 'minecraft:air' "breaking the destination takes the source"

echo "== slice 18: a blocked bridge front destroys its source with drops =="
# Upstream KineticBridgeBlock.tick: when the front position is neither the
# required destination nor replaceable, the source is destroyed with
# destroyBlock(pos, true) - its own loot drops as item entities, which a
# nearby survival player picks up. The differential is the same rig with a
# free front: the source stays, makes its destination and drops nothing.
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
setblock "10 99 59 minecraft:stone"
setblock "10 99 60 minecraft:stone"
setblock "11 100 60 minecraft:stone"
ctl command "execute in minecraft:the_end run tp @s 10.5 100.0 59.5" >/dev/null
ctl wait 5 >/dev/null
setblock "10 100 60 createconnected:kinetic_bridge[facing=east]"
ctl wait 60 >/dev/null
expect_state 10 100 60 'minecraft:air' "the blocked bridge source was destroyed"
echo "entities near the destroyed source:"
ctl entities 8 2>/dev/null | head -20 || true
# Walk over the dropped item to pick it up (the drop is a world item entity,
# as upstream's destroyBlock(pos, true) spawns it).
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
bridge_inv=$(ctl inventory | jq -r '.counts["createconnected:kinetic_bridge"] // 0')
echo "kinetic_bridge in the inventory after the blocked-front destroy: $bridge_inv"
[ "$bridge_inv" = 1 ] || fail "expected exactly one kinetic bridge picked up from the blocked source, the inventory has $bridge_inv"
# Control: the same source with a free front stays, makes its destination and
# drops nothing (the differential that a constant answer fails).
setblock "10 100 65 createconnected:kinetic_bridge[facing=east]"
ctl wait 60 >/dev/null
expect_state 10 100 65 'createconnected:kinetic_bridge[facing=east]' "a free front keeps the bridge source"
expect_state 11 100 65 'createconnected:kinetic_bridge_destination[facing=east]' "the control made its destination"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
control_inv=$(ctl inventory | jq -r '.counts["createconnected:kinetic_bridge"] // 0')
echo "kinetic_bridge in the inventory after the valid-destination control: $control_inv"
[ "$control_inv" = "$bridge_inv" ] || fail "the valid-destination control must drop nothing ($bridge_inv -> $control_inv)"
ctl command "execute in minecraft:the_end run tp @s 10.5 100.0 62.5 180 20" >/dev/null
ctl wait 5 >/dev/null
ctl screenshot "$SHOT_DIR/bridge-blocked.png" >/dev/null 2>&1 || echo "bridge-blocked screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/bridge-blocked.png" ]; then
    sha256sum "$SHOT_DIR/bridge-blocked.png"
    echo "SHOT:$SHOT_DIR/bridge-blocked.png"
fi
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== slice 19: a wrong-facing bridge destination destroys its source =="
# Upstream KineticBridgeBlock.tick compares the front with the required
# destination by whole state (id AND facing): a destination half facing
# elsewhere is neither wanted nor replaceable, so the source is destroyed with
# destroyBlock(pos, true) - exactly like any other blocked front. The port used
# to correct the wrong-facing destination in place. That destination then
# removes itself (its own tick, setBlockAndUpdate(air)) with no second drop, so
# the inventory holds exactly one kinetic bridge. The differential is the same
# rig with the correct [facing=east] destination: both halves stay.
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
setblock "10 100 60 minecraft:air"
setblock "11 100 60 minecraft:air"
ctl command "execute in minecraft:the_end run tp @s 10.5 100.0 59.5" >/dev/null
ctl wait 5 >/dev/null
# Place the source first with a free front so it creates its own [facing=east]
# destination at 11,100,60; then rewrite that destination's state to
# [facing=north] in place. Rewriting the state triggers one re-solve where the
# source sees the wrong-facing destination and the destination sees no valid
# source, so the 60/11 pair cannot vanish by a tick between two placements.
setblock "10 100 60 createconnected:kinetic_bridge[facing=east]"
ctl wait 60 >/dev/null
expect_state 10 100 60 'createconnected:kinetic_bridge[facing=east]' "the source placed for the wrong-facing rig"
expect_state 11 100 60 'createconnected:kinetic_bridge_destination[facing=east]' "its destination was made facing east"
setblock "11 100 60 createconnected:kinetic_bridge_destination[facing=north]"
ctl wait 60 >/dev/null
expect_state 10 100 60 'minecraft:air' "the wrong-facing destination destroyed its source"
expect_state 11 100 60 'minecraft:air' "the wrong-facing destination removed itself"
echo "entities near the destroyed source:"
ctl entities 8 2>/dev/null | head -20 || true
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
wrong_inv=$(ctl inventory | jq -r '.counts["createconnected:kinetic_bridge"] // 0')
echo "kinetic_bridge in the inventory after the wrong-facing destroy: $wrong_inv"
[ "$wrong_inv" = 1 ] || fail "expected exactly one kinetic bridge from the source (the destination drops nothing), the inventory has $wrong_inv"
# Differential: the same source rig with the correct [facing=east] destination
# keeps both halves and drops nothing (a constant answer fails one of the two).
setblock "10 100 75 createconnected:kinetic_bridge[facing=east]"
ctl wait 60 >/dev/null
expect_state 10 100 75 'createconnected:kinetic_bridge[facing=east]' "the correct destination keeps its source"
expect_state 11 100 75 'createconnected:kinetic_bridge_destination[facing=east]' "the correct destination stays"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
kept_inv=$(ctl inventory | jq -r '.counts["createconnected:kinetic_bridge"] // 0')
echo "kinetic_bridge in the inventory after the correct-destination differential: $kept_inv"
[ "$kept_inv" = "$wrong_inv" ] || fail "the correct destination must drop nothing ($wrong_inv -> $kept_inv)"
setblock "12 99 75 minecraft:stone"
ctl command "execute in minecraft:the_end run tp @s 12.5 100.0 75.5 90 20" >/dev/null
ctl wait 5 >/dev/null
ctl screenshot "$SHOT_DIR/bridge-wrong-facing.png" >/dev/null 2>&1 || echo "bridge-wrong-facing screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/bridge-wrong-facing.png" ]; then
    sha256sum "$SHOT_DIR/bridge-wrong-facing.png"
    echo "SHOT:$SHOT_DIR/bridge-wrong-facing.png"
fi
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== slice 21: the inverted clutch (redstone-powered coupling) =="
# Upstream InvertedClutchBlock extends ClutchBlock: neighborChanged sets POWERED
# from hasNeighborSignal(pos), and the inverted clutch relays rotation only
# while powered - the inverse of the parent clutch's powered=false pass
# condition. Our rig puts an inverted clutch between a fwd parent shaft and a
# shear pin, with a lever directly above it as the redstone source. The same
# rig with create_reborn:clutch is the differential: unpowered passes fwd,
# powered stops. Both conversion recipes are crafted in craft_check.py's 2x2
# grid (result ids/counts and ingredient consumption asserted).
setblock "8 100 38 create_reborn:shaft[axis=x,speed=fwd]"
setblock "9 100 38 createconnected:inverted_clutch[axis=x,powered=false]"
setblock "10 100 38 createconnected:shear_pin[axis=x,speed=stop]"
setblock "9 101 38 minecraft:lever[face=floor,facing=north,powered=false]"
ctl wait 30 >/dev/null
expect_state 9 100 38 'createconnected:inverted_clutch[axis=x,powered=false]' "inverted clutch starts unpowered"
expect_state 10 100 38 'createconnected:shear_pin[axis=x,speed=stop' "pin stops behind the unpowered inverted clutch"
# Flip the lever on: the redstone signal must drive powered=true on the clutch,
# which then couples the shaft through to the pin.
setblock "9 101 38 minecraft:lever[face=floor,facing=north,powered=true]"
ctl wait 30 >/dev/null
expect_state 9 101 38 'minecraft:lever[face=floor,facing=north,powered=true]' "lever is powered"
expect_state 9 100 38 'createconnected:inverted_clutch[axis=x,powered=true]' "redstone signal drove powered=true on the inverted clutch"
expect_state 10 100 38 'createconnected:shear_pin[axis=x,speed=fwd]' "powered inverted clutch forwards the shaft"
inv_reply=$(ask "ccp_speed" "ccp speed 10 100 38")
echo "inverted clutch /ccp speed reply: '$inv_reply'"
case "$inv_reply" in
    *"ccp_speed createconnected:shear_pin at 10 100 38 rpm=32 class=fwd"*) echo "OK /ccp exact readout through the powered inverted clutch" ;;
    *) fail "expected exact ccp_speed fwd readout through the powered inverted clutch, got: '$inv_reply'" ;;
esac
ctl command "execute in minecraft:the_end run tp @s 11.5 101.0 36.5 90 15" >/dev/null
ctl wait 5 >/dev/null
ctl screenshot "$SHOT_DIR/inverted-clutch.png" >/dev/null 2>&1 || echo "inverted-clutch screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/inverted-clutch.png" ]; then
    sha256sum "$SHOT_DIR/inverted-clutch.png"
    echo "SHOT:$SHOT_DIR/inverted-clutch.png"
fi
# Flip the lever off: powered returns to false and the pin drains to stop.
setblock "9 101 38 minecraft:lever[face=floor,facing=north,powered=false]"
ctl wait 30 >/dev/null
expect_state 9 100 38 'createconnected:inverted_clutch[axis=x,powered=false]' "inverted clutch returned to unpowered"
expect_state 10 100 38 'createconnected:shear_pin[axis=x,speed=stop' "pin drained when the lever flipped off"
# Differential on the parent clutch, same geometry: unpowered passes fwd,
# powered stops (a constant answer fails one of the two).
setblock "8 100 40 create_reborn:shaft[axis=x,speed=fwd]"
setblock "9 100 40 create_reborn:clutch[axis=x,powered=false,speed=stop]"
setblock "10 100 40 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 30 >/dev/null
expect_state 10 100 40 'createconnected:shear_pin[axis=x,speed=fwd]' "unpowered parent clutch passes fwd"
setblock "9 100 40 create_reborn:clutch[axis=x,powered=true,speed=fwd]"
ctl wait 30 >/dev/null
expect_state 10 100 40 'createconnected:shear_pin[axis=x,speed=stop' "powered parent clutch stops the pin"
# Loot table: a survival pickaxe break of the inverted clutch drops exactly 1.
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give minecraft:iron_pickaxe 1 >/dev/null
ctl wait 10 >/dev/null
select_held minecraft:iron_pickaxe || fail "could not hold the pickaxe for the inverted clutch loot break"
setblock "6 100 38 createconnected:inverted_clutch[axis=x,powered=false]"
ctl wait 10 >/dev/null
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 38.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 6 100 38 >/dev/null 2>&1 || true
clutch_broken=$(ctl break 6 100 38)
echo "inverted clutch break reply: $(echo "$clutch_broken" | jq -c '{block,block_before,drops}')"
clutch_own=$(echo "$clutch_broken" | jq -r '.drops["createconnected:inverted_clutch"] // 0')
echo "inverted_clutch drops from survival break: $clutch_own"
[ "$clutch_own" = "1" ] || fail "expected exactly 1 inverted_clutch from its loot table, break dropped $clutch_own"
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== slice 10: the lateral relay of the gearbox family =="
# A six-way gearbox relays between ANY two of its six faces, not only the
# opposite pair: a pin south of it is driven by a shaft west of it. The second
# rig is the same geometry with the pin on the opposite face (the straight
# case). Signs are upstream SixWayGearboxBlockEntity.getRotationSpeedModifier
# (axis direction equality, flipped when exactly one face lies on the block
# axis); flipping both sources to rev proves each pin mirrors rather than
# answers a constant.
setblock "0 100 92 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 92 createconnected:six_way_gearbox[axis=y]"
setblock "1 100 93 createconnected:shear_pin[axis=z,speed=stop]"
setblock "0 100 95 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 95 createconnected:six_way_gearbox[axis=y]"
setblock "2 100 95 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 60 >/dev/null
expect_state 0 100 92 'create_reborn:shaft[axis=x' "lateral driver placed"
expect_state 1 100 92 'createconnected:six_way_gearbox[axis=y]' "lateral six-way placed"
expect_state 1 100 93 'createconnected:shear_pin[axis=z,speed=rev' "the six-way relays laterally (south in, west out)"
expect_state 0 100 95 'create_reborn:shaft[axis=x' "straight driver placed"
expect_state 2 100 95 'createconnected:shear_pin[axis=x,speed=rev' "the six-way straight case stays inverted"
note_seq
reply=$(ask "ccp_speed" "ccp speed 1 100 93")
echo "ccp lateral reply: '$reply'"
case "$reply" in
    *"ccp_speed createconnected:shear_pin at 1 100 93 rpm=-32 class=rev"*) echo "OK readout lateral" ;;
    *) fail "expected exact lateral readout rpm=-32 class=rev, got: '$reply'" ;;
esac
ctl command "execute in minecraft:the_end run tp @s 3.5 101.0 92.5 90 20" >/dev/null
ctl wait 5 >/dev/null
ctl screenshot "$SHOT_DIR/lateral.png" >/dev/null 2>&1 || echo "lateral screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/lateral.png" ]; then
    sha256sum "$SHOT_DIR/lateral.png"
    echo "SHOT:$SHOT_DIR/lateral.png"
fi
setblock "0 100 92 create_reborn:shaft[axis=x,speed=rev]"
setblock "0 100 95 create_reborn:shaft[axis=x,speed=rev]"
ctl wait 60 >/dev/null
expect_state 1 100 93 'createconnected:shear_pin[axis=z,speed=fwd' "the lateral pin mirrors a rev source as fwd"
expect_state 2 100 95 'createconnected:shear_pin[axis=x,speed=fwd' "the straight pin mirrors a rev source as fwd"

echo "== slice 11: the encased cross connector (andesite/brass) =="
# The plain cross forwards a perpendicular connection and isolates its axis
# (slice 9); a casing click encases it in place keeping the axis and forwarding
# the same class, its loot drops the plain cross (upstream's encased loot
# table), and a sneak + wrench click strips the casing back. Every readback is
# a parsed `ctl block` state.
setblock "0 100 72 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 72 createconnected:cross_connector[axis=y]"
setblock "2 100 72 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 101 72 createconnected:shear_pin[axis=y,speed=stop]"
ctl wait 60 >/dev/null
expect_state 1 100 72 'createconnected:cross_connector[axis=y]' "plain cross placed"
expect_state 2 100 72 'createconnected:shear_pin[axis=x,speed=fwd' "the plain cross forwards before encasing"
expect_state 1 101 72 'createconnected:shear_pin[axis=y,speed=stop' "the plain cross isolates its axis face"
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give create_reborn:andesite_casing 2 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:andesite_casing || fail "could not hold the andesite casing"
echo "inventory before encasing: $(ctl inventory | jq -c '.counts')"
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 72.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 1 100 72 >/dev/null 2>&1 || true
encase_reply=$(ctl interact 1 100 72 2>&1); echo "encase interact reply: '$encase_reply'"
ctl wait 10 >/dev/null
if [ "$SELFTEST" = 1 ]; then
    expect_state 1 100 72 'createconnected:cross_connector[axis=y]' "SELFTEST inverted encasing (selftest, must fail)"
else
    expect_state 1 100 72 'createconnected:andesite_encased_cross_connector[axis=y]' "andesite casing encased the cross"
fi
remaining=$(ctl inventory | jq -r '.counts["create_reborn:andesite_casing"] // 0')
echo "andesite casing after encasing: $remaining"
[ "$remaining" = "1" ] || fail "expected one casing consumed (2 -> 1), got $remaining"
expect_state 2 100 72 'createconnected:shear_pin[axis=x,speed=fwd' "the encased cross forwards the same class"
expect_state 1 101 72 'createconnected:shear_pin[axis=y,speed=stop' "the encased cross still isolates its axis face"
ctl screenshot "$SHOT_DIR/encased.png" >/dev/null 2>&1 || echo "encased screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/encased.png" ]; then
    sha256sum "$SHOT_DIR/encased.png"
    echo "SHOT:$SHOT_DIR/encased.png"
fi
ctl give minecraft:iron_pickaxe 1 >/dev/null
ctl wait 10 >/dev/null
select_held minecraft:iron_pickaxe || fail "could not hold the pickaxe"
ctl look-at-block 1 100 72 >/dev/null 2>&1 || true
encased_broken=$(ctl break 1 100 72)
echo "encased break reply: $(echo "$encased_broken" | jq -c '{block,block_before,drops}')"
encased_own=$(echo "$encased_broken" | jq -r '.drops["createconnected:cross_connector"] // 0')
echo "cross_connector drops from the encased break: $encased_own"
[ "$encased_own" = "1" ] || fail "expected the encased cross to drop one cross connector, got $encased_own"
ctl wait 30 >/dev/null
expect_state 2 100 72 'createconnected:shear_pin[axis=x,speed=stop' "the pin drains after the encased cross goes"
# Brass variant: encase, read the block, then a sneak wrench strips it.
setblock "0 100 74 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 74 createconnected:cross_connector[axis=y]"
setblock "2 100 74 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 30 >/dev/null
ctl command "clear @s" >/dev/null
ctl give create_reborn:brass_casing 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:brass_casing || fail "could not hold the brass casing"
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 74.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 1 100 74 >/dev/null 2>&1 || true
encase_reply=$(ctl interact 1 100 74 2>&1); echo "brass encase reply: '$encase_reply'"
ctl wait 10 >/dev/null
expect_state 1 100 74 'createconnected:brass_encased_cross_connector[axis=y]' "brass casing encased the cross"
expect_state 2 100 74 'createconnected:shear_pin[axis=x,speed=fwd' "the brass encased cross forwards"
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench"
wrench_reply=$(ctl interact 1 100 74 --sneak 2>&1); echo "sneak wrench reply: '$wrench_reply'"
ctl wait 10 >/dev/null
expect_state 1 100 74 'createconnected:cross_connector[axis=y]' "the sneak wrench stripped the casing"
expect_state 2 100 74 'createconnected:shear_pin[axis=x,speed=fwd' "the stripped cross still forwards"
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== slice 12: the wrench turns a cross connector's axis =="
# Upstream CrossConnectorBlock implements IWrenchable: a non-sneak wrench
# click turns the pillar axis around the clicked face's axis (a click on the
# block's own axis keeps it, any other face swaps in the third axis). The rig
# proves the turn by behaviour as well as by state: a y shaft under the cross
# is isolated while the axis is y (the pin above stays stop) and forwards once
# the axis is z. The stick click is the same geometry with only the held item
# differing.
setblock "1 100 76 createconnected:cross_connector[axis=y]"
setblock "1 99 76 create_reborn:shaft[axis=y,speed=fwd]"
setblock "1 101 76 createconnected:shear_pin[axis=y,speed=stop]"
ctl wait 60 >/dev/null
expect_state 1 100 76 'createconnected:cross_connector[axis=y]' "wrench rig cross placed"
expect_state 1 101 76 'createconnected:shear_pin[axis=y,speed=stop' "the cross isolates its axis before the turn"
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench"
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 75.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 1 100 76 >/dev/null 2>&1 || true
wrench_reply=$(ctl interact 1 100 76 east 2>&1); echo "wrench turn reply: '$wrench_reply'"
ctl wait 60 >/dev/null
expect_state 1 100 76 'createconnected:cross_connector[axis=z]' "the wrench turned the axis y -> z on an east click"
expect_state 1 101 76 'createconnected:shear_pin[axis=y,speed=fwd' "the turned cross forwards the y shaft"
wrench_reply=$(ctl interact 1 100 76 east 2>&1); echo "second wrench reply: '$wrench_reply'"
ctl wait 60 >/dev/null
expect_state 1 100 76 'createconnected:cross_connector[axis=y]' "a second click turns z -> y"
expect_state 1 101 76 'createconnected:shear_pin[axis=y,speed=stop' "the pin drains back after the second turn"
ctl command "clear @s" >/dev/null
ctl give minecraft:stick 1 >/dev/null
ctl wait 10 >/dev/null
select_held minecraft:stick || fail "could not hold the stick"
stick_reply=$(ctl interact 1 100 76 east 2>&1); echo "stick reply: '$stick_reply'"
ctl wait 30 >/dev/null
expect_state 1 100 76 'createconnected:cross_connector[axis=y]' "a stick does not turn the cross"
# The encased cross inherits the turn; a sneak wrench still strips it.
setblock "1 100 78 createconnected:cross_connector[axis=y]"
ctl wait 20 >/dev/null
ctl command "clear @s" >/dev/null
ctl give create_reborn:andesite_casing 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:andesite_casing || fail "could not hold the casing"
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 77.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 1 100 78 >/dev/null 2>&1 || true
encase_reply=$(ctl interact 1 100 78 2>&1); echo "encase reply: '$encase_reply'"
ctl wait 10 >/dev/null
expect_state 1 100 78 'createconnected:andesite_encased_cross_connector[axis=y]' "the casing encased the cross for the turn"
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench for the encased turn"
wrench_reply=$(ctl interact 1 100 78 east 2>&1); echo "encased wrench reply: '$wrench_reply'"
ctl wait 30 >/dev/null
expect_state 1 100 78 'createconnected:andesite_encased_cross_connector[axis=z]' "the wrench turns the encased cross too"
wrench_reply=$(ctl interact 1 100 78 --sneak 2>&1); echo "sneak wrench reply: '$wrench_reply'"
ctl wait 10 >/dev/null
expect_state 1 100 78 'createconnected:cross_connector[axis=z]' "a sneak wrench still strips the casing, axis kept"

echo "== slice 13: a sneak wrench dismantles the plain cross =="
# Upstream IWrenchable.onSneakWrenched: a sneak click with the wrench destroys
# the block, giving Block.getDrops to a non-creative player
# (placeItemBackInInventory); a creative player gets nothing. The non-sneak
# click on the same block is slice 12's turn, never a removal.
expect_state 1 100 76 'createconnected:cross_connector[axis=y]' "the dismantle rig cross is back to axis=y"
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench for the dismantle"
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 75.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 1 100 76 >/dev/null 2>&1 || true
# Differential: the same click without sneaking turns the axis (slice 12).
turn_reply=$(ctl interact 1 100 76 east 2>&1); echo "non-sneak wrench reply: '$turn_reply'"
ctl wait 30 >/dev/null
expect_state 1 100 76 'createconnected:cross_connector[axis=z]' "a non-sneak wrench click turns, never dismantles"
cross_before=$(ctl inventory | jq -r '.counts["createconnected:cross_connector"] // 0')
echo "cross_connector before the sneak wrench: $cross_before"
dismantle_reply=$(ctl interact 1 100 76 --sneak 2>&1); echo "sneak wrench dismantle reply: '$dismantle_reply'"
ctl wait 30 >/dev/null
if [ "$SELFTEST" = 1 ]; then
    expect_state 1 100 76 'createconnected:cross_connector[axis=z]' "SELFTEST inverted dismantle (selftest, must fail)"
else
    expect_state 1 100 76 'minecraft:air' "the sneak wrench removed the plain cross"
fi
cross_after=$(ctl inventory | jq -r '.counts["createconnected:cross_connector"] // 0')
echo "cross_connector after the sneak wrench: $cross_after"
[ "$cross_after" = "$((cross_before + 1))" ] || fail "expected the dismantled cross in the inventory ($cross_before -> $cross_after)"
# Creative differential: upstream skips the drops for a creative player.
setblock "1 100 84 createconnected:cross_connector[axis=y]"
ctl wait 20 >/dev/null
ctl command "gamemode creative" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench (creative)"
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 83.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 1 100 84 >/dev/null 2>&1 || true
cross_before=$(ctl inventory | jq -r '.counts["createconnected:cross_connector"] // 0')
dismantle_reply=$(ctl interact 1 100 84 --sneak 2>&1); echo "creative sneak wrench reply: '$dismantle_reply'"
ctl wait 30 >/dev/null
expect_state 1 100 84 'minecraft:air' "a creative player still removes the cross"
cross_after=$(ctl inventory | jq -r '.counts["createconnected:cross_connector"] // 0')
echo "creative cross_connector $cross_before -> $cross_after"
[ "$cross_after" = "$cross_before" ] || fail "a creative player must get no drops ($cross_before -> $cross_after)"

echo "== slice 14: a sneak wrench dismantles the other junctions =="
# Upstream: ParallelGearboxBlock and SixWayGearboxBlock (RotatedPillarKineticBlock,
# whose IRotate extends IWrenchable) and both bridge halves inherit
# IWrenchable.onSneakWrenched's default (destroyBlock(pos,false) after giving
# Block.getDrops to a non-creative player); the bridge destination overrides it
# to retarget a still-valid source, whose removal takes the destination without
# a second drop. The non-sneak click is the differential: it never removes.
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench for the junction dismantle"
setblock "6 100 20 createconnected:parallel_gearbox[axis=y]"
ctl wait 20 >/dev/null
expect_state 6 100 20 'createconnected:parallel_gearbox[axis=y]' "the parallel gearbox to dismantle is placed"
before=$(ctl inventory | jq -r '.counts["createconnected:parallel_gearbox"] // 0')
echo "parallel_gearbox before the sneak wrench: $before"
ctl command "execute in minecraft:the_end run tp @s 7.5 101.0 19.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 6 100 20 >/dev/null 2>&1 || true
reply=$(ctl interact 6 100 20 --sneak 2>&1); echo "parallel sneak wrench reply: '$reply'"
ctl wait 30 >/dev/null
if [ "$SELFTEST" = 1 ]; then
    expect_state 6 100 20 'createconnected:parallel_gearbox[axis=y]' "SELFTEST inverted junction dismantle (selftest, must fail)"
else
    expect_state 6 100 20 'minecraft:air' "the sneak wrench removed the parallel gearbox"
fi
after=$(ctl inventory | jq -r '.counts["createconnected:parallel_gearbox"] // 0')
echo "parallel_gearbox after the sneak wrench: $after"
[ "$after" = "$((before + 1))" ] || fail "expected the dismantled parallel gearbox in the inventory ($before -> $after)"
# Non-sneak differential: the same click leaves the gearbox and its relay.
setblock "4 100 24 create_reborn:shaft[axis=x,speed=fwd]"
setblock "5 100 24 createconnected:parallel_gearbox[axis=y]"
setblock "6 100 24 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 60 >/dev/null
expect_state 6 100 24 'createconnected:shear_pin[axis=x,speed=rev' "the parallel gearbox relays before the click"
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 23.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 5 100 24 >/dev/null 2>&1 || true
reply=$(ctl interact 5 100 24 2>&1); echo "non-sneak wrench reply on the parallel gearbox: '$reply'"
ctl wait 30 >/dev/null
expect_state 5 100 24 'createconnected:parallel_gearbox[axis=y]' "a non-sneak wrench click does not dismantle"
expect_state 6 100 24 'createconnected:shear_pin[axis=x,speed=rev' "the gearbox still relays after the click"
# Creative differential: the six-way is removed and drops nothing.
setblock "6 100 22 createconnected:six_way_gearbox[axis=y]"
ctl wait 20 >/dev/null
ctl command "gamemode creative" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench (creative)"
ctl command "execute in minecraft:the_end run tp @s 7.5 101.0 21.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 6 100 22 >/dev/null 2>&1 || true
before=$(ctl inventory | jq -r '.counts["createconnected:six_way_gearbox"] // 0')
reply=$(ctl interact 6 100 22 --sneak 2>&1); echo "creative six-way sneak reply: '$reply'"
ctl wait 30 >/dev/null
expect_state 6 100 22 'minecraft:air' "a creative player still removes the six-way"
after=$(ctl inventory | jq -r '.counts["createconnected:six_way_gearbox"] // 0')
echo "creative six_way_gearbox $before -> $after"
[ "$after" = "$before" ] || fail "a creative player must get no drops ($before -> $after)"
# Bridge destination retarget: the sneak wrench on the destination destroys
# its source, and the pair goes with exactly one item.
setblock "6 100 26 createconnected:kinetic_bridge[facing=east]"
ctl wait 20 >/dev/null
expect_state 7 100 26 'createconnected:kinetic_bridge_destination[facing=east]' "the bridge made its destination"
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench for the bridge dismantle"
before=$(ctl inventory | jq -r '.counts["createconnected:kinetic_bridge"] // 0')
echo "kinetic_bridge before the destination sneak wrench: $before"
ctl command "execute in minecraft:the_end run tp @s 8.5 101.0 25.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 7 100 26 >/dev/null 2>&1 || true
reply=$(ctl interact 7 100 26 --sneak 2>&1); echo "bridge destination sneak wrench reply: '$reply'"
ctl wait 30 >/dev/null
expect_state 7 100 26 'minecraft:air' "the destination went with its source"
expect_state 6 100 26 'minecraft:air' "a sneak wrench on the destination took the source"
after=$(ctl inventory | jq -r '.counts["createconnected:kinetic_bridge"] // 0')
echo "kinetic_bridge after the destination sneak wrench: $after"
[ "$after" = "$((before + 1))" ] || fail "expected one kinetic bridge from the source ($before -> $after)"
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== slice 15: the wrench turns the gearbox derivatives =="
# Upstream IRotate extends IWrenchable, so RotatedPillarKineticBlock inherits
# IWrenchable.getRotatedBlockState over AXIS: a non-sneak wrench click turns a
# gearbox's axis 90 degrees around the clicked face exactly as it turns the
# cross family. The parallel gearbox is proved by behaviour, not only by its
# state: while its axis is y the pin above it sits on the axis face (no shaft)
# and stays stop; after an east click the axis is z, so the up face becomes a
# shaft face and the same pin relays the west shaft inverted. A second east
# click turns it back and the pin drains. The own-axis click (on the clear top
# face, before the pin above exists) and the stick are same-geometry controls,
# and the six-way inherits the turn.
setblock "4 100 32 create_reborn:shaft[axis=x,speed=fwd]"
setblock "5 100 32 createconnected:parallel_gearbox[axis=y]"
setblock "6 100 32 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 60 >/dev/null
expect_state 4 100 32 'create_reborn:shaft[axis=x' "gearbox turn driver placed"
expect_state 5 100 32 'createconnected:parallel_gearbox[axis=y]' "the gearbox to turn is placed"
expect_state 6 100 32 'createconnected:shear_pin[axis=x,speed=rev' "the gearbox relays before the turn"
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench for the gearbox turn"
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 31.5" >/dev/null
ctl wait 5 >/dev/null
reply=$(ctl interact 5 100 32 up 2>&1); echo "own-axis gearbox wrench reply: '$reply'"
ctl wait 30 >/dev/null
expect_state 5 100 32 'createconnected:parallel_gearbox[axis=y]' "a click on the gearbox's own axis keeps it"
# The relay differential: the pin above is the axis face while axis=y.
setblock "5 101 32 createconnected:shear_pin[axis=y,speed=stop]"
ctl wait 60 >/dev/null
expect_state 5 101 32 'createconnected:shear_pin[axis=y,speed=stop' "the axis face is isolated while axis=y"
ctl look-at-block 5 100 32 >/dev/null 2>&1 || true
reply=$(ctl interact 5 100 32 east 2>&1); echo "gearbox wrench reply: '$reply'"
ctl wait 60 >/dev/null
if [ "$SELFTEST" = 1 ]; then
    expect_state 5 100 32 'createconnected:parallel_gearbox[axis=y]' "SELFTEST inverted gearbox turn (selftest, must fail)"
else
    expect_state 5 100 32 'createconnected:parallel_gearbox[axis=z]' "the wrench turned the gearbox y -> z on an east click"
fi
expect_state 5 101 32 'createconnected:shear_pin[axis=y,speed=rev' "the turned gearbox relays the west shaft through its up face"
ctl screenshot "$SHOT_DIR/gearbox-turn.png" >/dev/null 2>&1 || echo "gearbox-turn screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/gearbox-turn.png" ]; then
    sha256sum "$SHOT_DIR/gearbox-turn.png"
    echo "SHOT:$SHOT_DIR/gearbox-turn.png"
fi
reply=$(ctl interact 5 100 32 east 2>&1); echo "second gearbox wrench reply: '$reply'"
ctl wait 60 >/dev/null
expect_state 5 100 32 'createconnected:parallel_gearbox[axis=y]' "a second east click turns z -> y"
expect_state 5 101 32 'createconnected:shear_pin[axis=y,speed=stop' "the pin drains after the second turn"
ctl command "clear @s" >/dev/null
ctl give minecraft:stick 1 >/dev/null
ctl wait 10 >/dev/null
select_held minecraft:stick || fail "could not hold the stick for the gearbox control"
reply=$(ctl interact 5 100 32 east 2>&1); echo "stick reply on the gearbox: '$reply'"
ctl wait 30 >/dev/null
expect_state 5 100 32 'createconnected:parallel_gearbox[axis=y]' "a stick does not turn the gearbox"
# The six-way inherits the same turn: an up click on axis=z reads axis=x.
setblock "10 100 34 createconnected:six_way_gearbox[axis=z]"
ctl wait 20 >/dev/null
ctl command "clear @s" >/dev/null
ctl give create_reborn:wrench 1 >/dev/null
ctl wait 10 >/dev/null
select_held create_reborn:wrench || fail "could not hold the wrench for the six-way turn"
ctl command "execute in minecraft:the_end run tp @s 11.5 101.0 33.5" >/dev/null
ctl wait 5 >/dev/null
reply=$(ctl interact 10 100 34 up 2>&1); echo "six-way wrench reply: '$reply'"
ctl wait 30 >/dev/null
expect_state 10 100 34 'createconnected:six_way_gearbox[axis=x]' "the six-way turns like the parallel gearbox"

echo "== native readout /ccp speed =="
# The pin A rig sits on the End's central island, where the dragon can break
# blocks; the readout is re-established here so it asserts the reply format
# (the mirroring itself was asserted above) instead of a dragon fly-through.
echo "pin A before the readout: $(ctl block 1 100 0 | jq -c '.state // .')"
setblock "0 100 0 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 0 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 60 >/dev/null
note_seq
reply=$(ask "ccp_speed" "ccp speed 1 100 0")
echo "ccp pin A reply: '$reply'"
case "$reply" in
    *"ccp_speed createconnected:shear_pin at 1 100 0 rpm=32 class=fwd"*) echo "OK readout pin A" ;;
    *) fail "expected exact pin A readout, got: '$reply'" ;;
esac
note_seq
reply=$(ask "ccp_speed refused" "ccp speed 0 100 15")
echo "ccp refused reply: '$reply'"
case "$reply" in
    *"ccp_speed refused"*) echo "OK readout refused" ;;
    *) fail "expected refusal for non-pin position, got: '$reply'" ;;
esac

echo "== slice 3: crank family (craft, place, turn, release) =="
# Both crank wheels are crafted from the landed parent items in the player's
# own 2x2 grid (tools/craft_check.py asserts each result and consumption; the
# crafted items stay in hotbar slots for the placement legs below). The
# creative inventory has no crafting grid, so this leg runs in survival - and
# a survival player over open air falls into the void mid-craft, so the leg
# first gets a floor and a known standing spot beside the table.
setblock "5 99 65 minecraft:stone"
ctl command "execute in minecraft:the_end run tp @s 5.5 100.0 65.5" >/dev/null
ctl wait 5 >/dev/null
ctl command "gamemode survival" >/dev/null 2>&1 || true
python3 "$HERE/tools/craft_check.py" "$SOCK" "$CTL" 8 100 65 || fail "crank-wheel and gearbox-derivative recipes did not craft"
ctl command "gamemode creative" >/dev/null 2>&1 || true

# The crafted cross connector places as an item: with nothing kinetic nearby
# and the player looking west, its axis is the look axis (upstream
# CrossConnectorBlock.getStateForPlacement), so the parsed state proves the
# placement part ran.
ctl command "execute in minecraft:the_end run tp @s 0.5 101.0 67.5 90 0" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 0 100 65 --item createconnected:cross_connector 2>&1)
echo "place cross_connector reply: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 0 100 65 'createconnected:cross_connector[axis=x' "a placed cross connector takes the looking axis"

# The crafted small crank is placed as an item (the item -> block round trip)
# and read back before the turn layout replaces it.
ctl command "execute in minecraft:the_end run tp @s 3.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 5 100 50 --item createconnected:crank_wheel 2>&1)
echo "place crank_wheel reply: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 5 100 50 'createconnected:crank_wheel[' "crafted crank_wheel placed"
expect_state 5 100 50 'speed=stop' "placed crank starts stopped"

echo "== slice 3: a turned crank drives a shear pin; release drains it =="
# Coaxial layout: crank at -x of its pin (and +x for the large one). The
# control crank is never clicked: same geometry, only the interaction differs.
setblock "0 100 50 createconnected:crank_wheel[axis=x,speed=stop]"
setblock "1 100 50 createconnected:shear_pin[axis=x,speed=stop]"
setblock "0 100 55 createconnected:crank_wheel[axis=x,speed=stop]"
setblock "1 100 55 createconnected:shear_pin[axis=x,speed=stop]"
setblock "10 100 50 createconnected:large_crank_wheel[axis=x,speed=stop]"
setblock "9 100 50 createconnected:shear_pin[axis=x,speed=stop]"
ctl wait 60 >/dev/null
expect_state 0 100 50 'createconnected:crank_wheel[axis=x,facing=north,speed=stop' "crank placed stopped"
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=stop' "un-turned crank leaves its pin stopped"
expect_state 1 100 55 'createconnected:shear_pin[axis=x,speed=stop' "control crank leaves its pin stopped"
expect_state 9 100 50 'createconnected:shear_pin[axis=x,speed=stop' "un-turned large crank leaves its pin stopped"

# Turn the small crank with an empty main hand (ctl interact is the block
# right-click the parent hand crank is turned by; use-item is the item path).
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 0 100 50 >/dev/null 2>&1 || true
ctl interact 0 100 50 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
expect_state 0 100 50 'createconnected:crank_wheel[axis=x,facing=north,speed=fwd' "turned crank runs"
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=fwd' "pin mirrors the turned crank"
note_seq
reply=$(ask "ccp_speed" "ccp speed 1 100 50")
echo "ccp crank reply: '$reply'"
case "$reply" in
    *"ccp_speed createconnected:shear_pin at 1 100 50 rpm=32 class=fwd"*) echo "OK readout crank" ;;
    *) fail "expected exact crank readout rpm=32 class=fwd, got: '$reply'" ;;
esac
# Frame of the turned crank beside its driven pin (same run, read-open later).
ctl screenshot "$SHOT_DIR/crank.png" >/dev/null 2>&1 || echo "crank screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/crank.png" ]; then
    sha256sum "$SHOT_DIR/crank.png"
    echo "SHOT:$SHOT_DIR/crank.png"
fi

# The large crank mirrors the same rule on its own pin.
ctl command "execute in minecraft:the_end run tp @s 12.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 10 100 50 >/dev/null 2>&1 || true
ctl interact 10 100 50 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
expect_state 10 100 50 'createconnected:large_crank_wheel[axis=x,facing=north,speed=fwd' "turned large crank runs"
expect_state 9 100 50 'createconnected:shear_pin[axis=x,speed=fwd' "pin mirrors the turned large crank"

# Release: the 100-tick window expires and both lines drain back to stop.
ctl wait 140 >/dev/null
expect_state 0 100 50 'createconnected:crank_wheel[axis=x,facing=north,speed=stop' "crank window expired"
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=stop' "pin drains after release"
expect_state 10 100 50 'createconnected:large_crank_wheel[axis=x,facing=north,speed=stop' "large crank window expired"
expect_state 9 100 50 'createconnected:shear_pin[axis=x,speed=stop' "large pin drains after release"

# A second use re-arms the window.
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 0 100 50 >/dev/null 2>&1 || true
ctl interact 0 100 50 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=fwd' "second use re-arms"

echo "== loot: break pin B in survival with its correct tool =="
# (The pin sits on the iron_block template with requires_tool, so a bare-hand
# survival break rolls no drop — measured in slice 1: drops={}. An iron
# pickaxe is the correct tool; the break reply's drops map is the assertion.)
ctl command "tp @s 1.5 101.0 5.5" >/dev/null
ctl wait 5 >/dev/null
ctl command "gamemode survival" >/dev/null 2>&1 || true
# The hotbar still holds the crafted wheels from the crank leg; clear it so
# the granted pickaxe lands in hotbar slot 1 and `select` can pick it.
ctl command "clear @s" >/dev/null
ctl give minecraft:iron_pickaxe 1 >/dev/null
ctl wait 5 >/dev/null
# `give` lands on a later tick than the command returns, so select can race it:
# retry until the status reply shows the pickaxe actually in hand.
held=""
for i in 1 2 3 4 5; do
    sel_reply=$(ctl select minecraft:iron_pickaxe 2>&1); echo "select pickaxe ($i): '$sel_reply'"
    held=$(ctl status | jq -r '.held.item // empty')
    [ "$held" = "minecraft:iron_pickaxe" ] && break
    ctl wait 5 >/dev/null
done
echo "held before the loot break: '${held:-}'"
[ "$held" = "minecraft:iron_pickaxe" ] || fail "the pickaxe never reached the hand (held='${held:-}')"
ctl look-at-block 1 100 5 >/dev/null 2>&1 || true
broken=$(ctl break 1 100 5)
echo "raw break reply: $broken"
echo "break reply: $(echo "$broken" | jq -c '{block,block_before,drops}')"
own=$(echo "$broken" | jq -r '.drops["createconnected:shear_pin"] // 0')
echo "shear_pin drops from survival break of pin B: $own"
[ "$own" = "1" ] || fail "expected exactly 1 shear pin from its loot table, break dropped $own"
ctl wait 20 >/dev/null
inv=$(ctl inventory | jq -r '.counts["createconnected:shear_pin"] // 0')
echo "shear_pin items in inventory after break: $inv"
[ "$inv" = "1" ] || fail "expected exactly 1 shear pin picked up, inventory has $inv"
# Same tool, same phase: the crafted crank placed at 5,100,50 drops itself.
ctl command "tp @s 3.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 5 100 50 >/dev/null 2>&1 || true
crank_broken=$(ctl break 5 100 50)
echo "crank break reply: $(echo "$crank_broken" | jq -c '{block,block_before,drops}')"
crank_own=$(echo "$crank_broken" | jq -r '.drops["createconnected:crank_wheel"] // 0')
echo "crank_wheel drops from survival break: $crank_own"
[ "$crank_own" = "1" ] || fail "expected exactly 1 crank_wheel from its loot table, break dropped $crank_own"
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "== removal counterfactual: take the fwd shaft away =="
setblock "0 100 0 minecraft:air"
ctl wait 60 >/dev/null
expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=stop' "pin A drained"

echo "== screenshot (same run, offscreen) =="
ctl command "execute in minecraft:the_end run tp @s 1.5 101.0 2.5" >/dev/null
ctl wait 10 >/dev/null
ctl screenshot "$SHOT_DIR/shear-pin.png" >/dev/null 2>&1 || echo "screenshot command failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/shear-pin.png" ]; then
    sha256sum "$SHOT_DIR/shear-pin.png"
    echo "SHOT:$SHOT_DIR/shear-pin.png"
fi

echo "== slice 16: a horizontal gearbox drops its vertical item variant =="
# Upstream ParallelGearboxBlock/SixWayGearboxBlock.getDrops: a vertical block
# (axis=y) keeps the loot table's own item, a horizontal one (axis=x|z) drops
# the vertical item variant. Each pair breaks the same gearbox on both axes in
# survival with the correct tool, from a cleared inventory, and reads the
# counts after a clean pickup: the axis is the only difference, so a constant
# answer fails one of the two.
ctl command "gamemode survival" >/dev/null 2>&1 || true
drop_pair() { # drop_pair X Z BLOCK OWN VERTICAL
    local x=$1 z=$2 block=$3 own=$4 vertical=$5 axis broken got_own got_vertical
    # A floor under the block: the player stands on the gearbox to break it and
    # lands in its one-block space afterwards, beside the dropped item, so the
    # pickup is real (a survival player over open air falls out of reach).
    setblock "$x 99 $z minecraft:stone"
    for axis in x y; do
        ctl command "clear @s" >/dev/null
        ctl give minecraft:iron_pickaxe 1 >/dev/null
        ctl wait 10 >/dev/null
        select_held minecraft:iron_pickaxe || fail "could not hold the pickaxe for the $block[$axis] break"
        setblock "$x 100 $z $block[axis=$axis]"
        ctl wait 20 >/dev/null
        expect_state "$x" 100 "$z" "$block[axis=$axis]" "$block[$axis] placed for the drop"
        ctl command "execute in minecraft:the_end run tp @s $((x)).5 101.0 $((z)).5" >/dev/null
        ctl wait 5 >/dev/null
        ctl look-at-block "$x" 100 "$z" >/dev/null 2>&1 || true
        broken=$(ctl break "$x" 100 "$z")
        echo "$block[$axis] break reply: $(echo "$broken" | jq -c '{block,block_before,drops}')"
        ctl wait 40 >/dev/null
        got_own=$(ctl inventory | jq -r ".counts[\"$own\"] // 0")
        got_vertical=$(ctl inventory | jq -r ".counts[\"$vertical\"] // 0")
        echo "$block[$axis] after the break: own=$got_own vertical=$got_vertical"
        if [ "$axis" = y ]; then
            [ "$got_own" = 1 ] || fail "$block[axis=y] must drop itself (own=$got_own)"
            [ "$got_vertical" = 0 ] || fail "$block[axis=y] must not drop the vertical item (got $got_vertical)"
        else
            [ "$got_own" = 0 ] || fail "$block[axis=x] must not drop itself (own=$got_own)"
            [ "$got_vertical" = 1 ] || fail "$block[axis=x] must drop the vertical item (got $got_vertical)"
            if [ "$SELFTEST" = gearboxdrop ] && [ "$block" = createconnected:parallel_gearbox ]; then
                # The family's own inverted leg: the default run just proved
                # the horizontal break yields the vertical item, so demanding
                # the opposite count MUST fail (the workflow accepts only an
                # exit 1 carrying this marker).
                [ "$got_vertical" = 0 ] || fail "SELFTEST inverted drop count: expected 0 vertical item from $block[axis=x], got $got_vertical (selftest: must fail)"
            fi
        fi
    done
}
drop_pair 8 40 createconnected:parallel_gearbox createconnected:parallel_gearbox createconnected:vertical_parallel_gearbox
drop_pair 8 44 createconnected:six_way_gearbox createconnected:six_way_gearbox createconnected:vertical_six_way_gearbox
# The variant is a working block item: it places its gearbox (default axis).
ctl command "clear @s" >/dev/null
ctl give createconnected:vertical_parallel_gearbox 1 >/dev/null
ctl wait 10 >/dev/null
select_held createconnected:vertical_parallel_gearbox || fail "could not hold the vertical parallel gearbox"
# A deterministic stance: the place needs a solid neighbour in reach and a
# clear look at it (run 51432848593 failed here with "no visible face" after
# the drop pair left the player elsewhere).
setblock "8 99 48 minecraft:stone"
setblock "8 99 47 minecraft:stone"
ctl command "execute in minecraft:the_end run tp @s 8.5 100.0 47.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 8 100 48 >/dev/null 2>&1 || true
place_reply=$(ctl place 8 100 48 --item createconnected:vertical_parallel_gearbox 2>&1)
echo "place vertical_parallel_gearbox reply: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 8 100 48 'createconnected:parallel_gearbox[axis=y]' "the vertical item places its gearbox"
ctl screenshot "$SHOT_DIR/gearbox-drop.png" >/dev/null 2>&1 || echo "gearbox-drop screenshot failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/gearbox-drop.png" ]; then
    sha256sum "$SHOT_DIR/gearbox-drop.png"
    echo "SHOT:$SHOT_DIR/gearbox-drop.png"
fi
ctl command "gamemode creative" >/dev/null 2>&1 || true

echo "PASS: createconnected shear pin (mirrors coaxial create_reborn neighbours: axial, facing, belt run and the machine kinetics saw/crushing wheel/millstone; water-wheel filler/perpendicular/disconnected controls stop; drained on removal) + crank family (both wheels crafted from parent items and consumed, handle side derived at placement axis=x facing=east vs axis=y facing=up, a cogwheel neighbour prefers its rotation axis while sneaking keeps the clicked face, turned crank drives its pin rpm=32 fwd, control crank stays stop, release drains, second use re-arms, loot drops itself) + gearbox derivatives (all four recipes crafted in a real table from parent items and consumed, cross connector forwards perpendicular to its axis and isolates its axis face, parallel gearbox relays inverted with no shaft on its axis, six-way relays inverted on side and axis faces, kinetic bridge makes its destination, forwards along facing and removes both halves together) + encased cross connector (andesite and brass casing clicks read the encased variant with the axis kept and one casing consumed, the encased cross forwards the same class and isolates its axis face, its loot drops the plain cross, a sneak wrench click strips it back) + wrench turn (a non-sneak wrench click turns the cross axis around the clicked face, the turned cross forwards what it isolated, a second click turns it back, a stick does not turn, the encased cross turns too and a sneak wrench still strips it) + sneak-wrench dismantle (a sneak wrench click destroys the plain cross and gives its drop to a survival player while a creative player gets none; the non-sneak click turns instead) + vertical gearbox items (a horizontal parallel or six-way gearbox drops its vertical item variant in survival, the vertical axis drops the block itself, proved as an axis pair; the variant places its gearbox) + inverted clutch (both conversion recipes crafted in a 2x2 grid from the parent's clutch and back with ingredients consumed; a lever's redstone signal sets powered=true on the inverted clutch and the pin reads fwd with exact /ccp rpm=32 class=fwd; flipping the lever off returns powered=false and drains the pin to stop; the parent clutch differential passes fwd unpowered and stops powered; survival pickaxe break drops exactly 1 inverted clutch)"
exit 0
