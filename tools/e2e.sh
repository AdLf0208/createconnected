#!/usr/bin/env bash
# In-game check for the Create: Connected shear pin (slice 1).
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
# Every readback is the parsed `ctl block` state, quoted verbatim. The native
# `/ccp speed` readout is asserted from the chat events. Removing the fwd
# shaft must drain pin A back to stop (the pin is solved from the world, not
# remembered). The survival-break loot leg asserts exactly one shear pin.
#
#   tools/e2e.sh             # GAME=<launcher-built game> CTL=<horizon-ctl>
#   SELFTEST=1 tools/e2e.sh  # inverts the pin-A assertion: MUST exit 1 naming
#                            # the observed fwd state.
#   EXPECT_MOD=0 tools/e2e.sh  # control leg on the unmodded game: the pin id
#                            # must be unknown and /ccp must not answer.
#
# Screenshots are taken inside this same run (--offscreen), after the parsed
# assertions pass; the caller read-opens them and records verdict + sha256,
# then deletes the PNGs (they never ship).
set -uo pipefail

SELFTEST=${SELFTEST:-0}
EXPECT_MOD=${EXPECT_MOD:-1}

PORT=/home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/createconnected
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
    rm -rf "$SCRATCH"
    echo "EXIT:$rc"
}
trap cleanup EXIT

fail() {
    echo "FAIL: $*" >&2
    ctl logs --lines 40 >&2 2>/dev/null || true
    exit 1
}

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
description = "Parent content root staged read-only from ports/create_reborn for the createconnected slice-1 e2e."
authors = ["AdLf0208"]
api = "0.2"
side = "both"
capabilities = ["registries"]
TOML
ctl launch --game "$GAME" --world CreateConnectedE2E --seed 20261216 --creative --offscreen --wait \
    --resources "$RES" --dev-mod "$PARENT_ROOT" >/dev/null || fail "launch failed"
ctl wait-ready 120 >/dev/null || fail "world never became ready"
note_seq

ctl command "execute in minecraft:the_end run fill -12 99 -6 14 99 16 minecraft:stone" >/dev/null
ctl command "execute in minecraft:the_end run tp @s 0.5 100.0 0.5" >/dev/null
ctl wait 20 >/dev/null
# Heal the chunk-load race (measured slice 1: the first fill can land before
# the chunks load — "That position is not loaded" — leaving the player over
# the void). Same fill again now that the player is in the End.
ctl command "execute in minecraft:the_end run fill -12 99 -6 14 99 16 minecraft:stone" >/dev/null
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

echo "== the pin layout: place parents, pins, controls =="
setblock "0 100 0 create_reborn:shaft[axis=x,speed=fwd]"
setblock "1 100 0 createconnected:shear_pin[axis=x,speed=stop]"
setblock "1 100 5 createconnected:shear_pin[axis=x,speed=stop]"
setblock "2 100 5 create_reborn:cogwheel[axis=x,speed=rev]"
setblock "1 100 10 createconnected:shear_pin[axis=x,speed=stop]"
setblock "2 100 10 create_reborn:shaft[axis=z,speed=fwd]"
setblock "10 100 0 createconnected:shear_pin[axis=x,speed=fwd]"
ctl wait 60 >/dev/null

echo "== parsed pin states after the solver ticks =="
if [ "$SELFTEST" = 1 ]; then
    expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=rev]' "SELFTEST inverted pin A (must fail)"
else
    expect_state 1 100 0 'createconnected:shear_pin[axis=x,speed=fwd]' "pin A mirrors fwd shaft on -x"
fi
expect_state 1 100 5 'createconnected:shear_pin[axis=x,speed=rev]' "pin B mirrors rev cogwheel on +x"
expect_state 1 100 10 'createconnected:shear_pin[axis=x,speed=stop]' "perpendicular control stays stop"
expect_state 10 100 0 'createconnected:shear_pin[axis=x,speed=stop]' "disconnected control drained to stop"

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

echo "== loot: break pin B in survival with its correct tool =="
# (The pin sits on the iron_block template with requires_tool, so a bare-hand
# survival break rolls no drop — measured in slice 1: drops={}. An iron
# pickaxe is the correct tool; the break reply's drops map is the assertion.)
ctl command "tp @s 1.5 101.0 5.5" >/dev/null
ctl wait 5 >/dev/null
ctl command "gamemode survival" >/dev/null 2>&1 || true
ctl give minecraft:iron_pickaxe 1 >/dev/null
ctl select 1 >/dev/null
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

echo "PASS: createconnected shear pin (mirrors coaxial create_reborn neighbours, perpendicular/disconnected controls stop, drained on removal)"
exit 0
