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
GAME=${GAME:-$HOME/.cache/horizon-e2e/7ec3f5b/createconnected/horizon-client}
CTL=${CTL:-/home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/_shared/bin/horizon-7ec3f5b/horizon-ctl}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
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

ctl command "execute in minecraft:the_end run fill -12 99 -6 14 99 60 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 0.5 100.0 0.5" >/dev/null
ctl wait 20 >/dev/null
# Heal the chunk-load race (measured slice 1: the first fill can land before
# the chunks load — "That position is not loaded" — leaving the player over
# the void). Same fill again now that the player is in the End.
ctl command "execute in minecraft:the_end run fill -12 99 -6 14 99 60 minecraft:stone" >/dev/null
ctl wait 10 >/dev/null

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
    expect_state 5 101 60 'createconnected:crank_wheel[axis=y,facing=down,speed=stop]' "SELFTEST inverted preferred facing (selftest, must fail)"
else
    expect_state 5 101 60 'createconnected:crank_wheel[axis=y,facing=up,speed=stop]' "cogwheel neighbour prefers axis=y, handle up"
fi
setblock "4 101 62 create_reborn:cogwheel[axis=y,speed=stop]"
ctl command "execute in minecraft:the_end run tp @s 6.5 101.0 62.5" >/dev/null
ctl wait 5 >/dev/null
place_reply=$(ctl place 5 101 62 --sneak --item createconnected:crank_wheel 2>&1)
echo "place crank at 5,101,62 beside cogwheel[axis=y] while sneaking: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 5 101 62 'createconnected:crank_wheel[axis=x,facing=east,speed=stop]' "sneaking keeps the clicked face"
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
    expect_state 5 101 58 'createconnected:crank_wheel[axis=x,facing=west,speed=stop]' "SELFTEST inverted crank facing (selftest, must fail)"
else
    expect_state 5 101 58 'createconnected:crank_wheel[axis=x,facing=east,speed=stop]' "crank against the east face reads axis=x facing=east"
fi
place_reply=$(ctl place 5 100 59 --item createconnected:crank_wheel 2>&1)
echo "place crank at 5,100,59 on the floor: '$place_reply'"
ctl wait 10 >/dev/null
expect_state 5 100 59 'createconnected:crank_wheel[axis=y,facing=up,speed=stop]' "crank on the floor reads axis=y facing=up"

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
    expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=fwd]' "pin A mirrors fwd shaft on -x"
fi
expect_state 1 100 5 'createconnected:shear_pin[axis=x,speed=rev]' "pin B mirrors rev cogwheel on +x"
expect_state 1 100 10 'createconnected:shear_pin[axis=x,speed=stop]' "perpendicular control stays stop"
expect_state 10 100 0 'createconnected:shear_pin[axis=x,speed=stop]' "disconnected control drained to stop"

echo "== slice 2: the parent's whole landed kinetic set"
# The control blocks are asserted present first: a setblock that silently
# failed would leave the pin stopped and make a "must stay stop" check vacuous.
expect_state 0 100 20 'create_reborn:gearbox[axis=x' "gearbox placed"
expect_state 0 100 25 'create_reborn:clutch[axis=x' "clutch placed"
expect_state 2 100 30 'create_reborn:speedometer' "speedometer placed"
expect_state 0 100 35 'create_reborn:belt[axis=x' "belt placed"
expect_state 0 100 40 'create_reborn:large_water_wheel[axis=x,extension=true' "water wheel filler placed"
expect_state 1 100 20 'createconnected:shear_pin[axis=x,speed=rev]' "pin mirrors rev gearbox on -x"
expect_state 1 100 25 'createconnected:shear_pin[axis=x,speed=fwd]' "pin mirrors fwd clutch on -x"
expect_state 1 100 30 'createconnected:shear_pin[axis=x,speed=rev]' "pin mirrors rev speedometer (west = x) on +x"
expect_state 1 100 35 'createconnected:shear_pin[axis=x,speed=fwd]' "pin mirrors fwd belt run at its end"
expect_state 1 100 40 'createconnected:shear_pin[axis=x,speed=stop]' "water wheel filler is not a kinetic node"

echo "== native readout /ccp speed =="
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
# creative inventory has no crafting grid, so this leg runs in survival.
ctl command "gamemode survival" >/dev/null 2>&1 || true
python3 "$HERE/tools/craft_check.py" "$SOCK" "$CTL" || fail "crank-wheel recipes did not craft"
ctl command "gamemode creative" >/dev/null 2>&1 || true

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
expect_state 0 100 50 'createconnected:crank_wheel[axis=x,facing=north,speed=stop]' "crank placed stopped"
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=stop]' "un-turned crank leaves its pin stopped"
expect_state 1 100 55 'createconnected:shear_pin[axis=x,speed=stop]' "control crank leaves its pin stopped"
expect_state 9 100 50 'createconnected:shear_pin[axis=x,speed=stop]' "un-turned large crank leaves its pin stopped"

# Turn the small crank with an empty main hand (ctl interact is the block
# right-click the parent hand crank is turned by; use-item is the item path).
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 0 100 50 >/dev/null 2>&1 || true
ctl interact 0 100 50 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
expect_state 0 100 50 'createconnected:crank_wheel[axis=x,facing=north,speed=fwd]' "turned crank runs"
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=fwd]' "pin mirrors the turned crank"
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
expect_state 10 100 50 'createconnected:large_crank_wheel[axis=x,facing=north,speed=fwd]' "turned large crank runs"
expect_state 9 100 50 'createconnected:shear_pin[axis=x,speed=fwd]' "pin mirrors the turned large crank"

# Release: the 100-tick window expires and both lines drain back to stop.
ctl wait 140 >/dev/null
expect_state 0 100 50 'createconnected:crank_wheel[axis=x,facing=north,speed=stop]' "crank window expired"
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=stop]' "pin drains after release"
expect_state 10 100 50 'createconnected:large_crank_wheel[axis=x,facing=north,speed=stop]' "large crank window expired"
expect_state 9 100 50 'createconnected:shear_pin[axis=x,speed=stop]' "large pin drains after release"

# A second use re-arms the window.
ctl command "execute in minecraft:the_end run tp @s 2.5 101.0 50.5" >/dev/null
ctl wait 5 >/dev/null
ctl look-at-block 0 100 50 >/dev/null 2>&1 || true
ctl interact 0 100 50 >/dev/null 2>&1 || true
ctl wait 20 >/dev/null
expect_state 1 100 50 'createconnected:shear_pin[axis=x,speed=fwd]' "second use re-arms"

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
ctl select minecraft:iron_pickaxe >/dev/null
ctl wait 5 >/dev/null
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
expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=stop]' "pin A drained"

echo "== screenshot (same run, offscreen) =="
ctl command "execute in minecraft:the_end run tp @s 1.5 101.0 2.5" >/dev/null
ctl wait 10 >/dev/null
ctl screenshot "$SHOT_DIR/shear-pin.png" >/dev/null 2>&1 || echo "screenshot command failed (parsed states above remain primary)"
if [ -f "$SHOT_DIR/shear-pin.png" ]; then
    sha256sum "$SHOT_DIR/shear-pin.png"
    echo "SHOT:$SHOT_DIR/shear-pin.png"
fi

echo "PASS: createconnected shear pin (mirrors coaxial create_reborn neighbours: axial, facing and belt run; water-wheel filler/perpendicular/disconnected controls stop; drained on removal) + crank family (both wheels crafted from parent items and consumed, handle side derived at placement axis=x facing=east vs axis=y facing=up, a cogwheel neighbour prefers its rotation axis while sneaking keeps the clicked face, turned crank drives its pin rpm=32 fwd, control crank stays stop, release drains, second use re-arms, loot drops itself)"
exit 0
