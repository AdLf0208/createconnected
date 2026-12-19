//! Create: Connected — the one `impl Hooks` at the crate root.
//!
//! Slices 1–3: the shear pin, a coaxial connector bound to the landed parent
//! surface of `create_reborn` (every landed kinetic node, read here by its
//! block-state string — never upstream `create:` ids), and the crank family,
//! player-driven sources that turn a coaxial line for a short window. The
//! rules live in [`runtime`] (pure, unit-tested); this module is only the glue:
//!
//! | Hook | When it runs | What the glue does |
//! |---|---|---|
//! | [`BlockPart::state_for_placement`] | a crank wheel is about to take its placed state | derives its `axis` and handle side (`facing`) from the clicked face |
//! | [`Hooks::right_click_block`] | a player right-clicks a block | arms a crank wheel's turn window (and writes its forward speed class) |
//! | [`Hooks::block_changed`] | a block state was committed | tracks shear pins per dimension and marks the dimension dirty when a pin, a crank wheel or a parent kinetic block changes |
//! | [`Hooks::level_tick_post`] | after a level's tick pass, that level in place | ticks crank-wheel windows down (expiry stops the wheel), then re-solves each tracked pin from its two coaxial neighbours and writes the speed class into its `speed` property |
//! | [`Hooks::server_tick`] | start of a running server tick | drops all state when the world epoch changes |
//! | [`Hooks::player_command`] | a player typed `/ccp speed …` | replies with the exact solved state + RPM for one pin |
//!
//! The pin's overstress snap is not wired: the parent solver carries speed
//! only, with no stress/capacity model to snap against (recorded in
//! `notes.md` as `blocked(parent-surface: create_reborn stress model)`).
use std::collections::{HashMap, HashSet};
use std::sync::{Mutex, MutexGuard};

use mod_api::{
    self, BlockChangedEvent, Command, Flow, Hand, Hooks, HostSide, LevelHost, LevelKey, LevelRef,
    LevelTickPostEvent, PlayerCommandEvent, RegisterCommandsEvent, Registrar, RegistrationContext,
    RightClickBlockEvent, ServerHost, ServerTickEvent, ServerTickPhase, Text, WorldEpoch,
};

pub mod runtime;

use runtime::{Axis, Neighbour, SpeedClass};

const PIN: &str = "createconnected:shear_pin";

#[derive(Default)]
struct Core {
    epoch: Option<WorldEpoch>,
    /// Dimensions that changed under us and owe a re-solve at the next pass.
    dirty: HashSet<LevelKey>,
    /// Shear pins seen per dimension, as `(dimension, pos)`.
    pins: HashSet<(LevelKey, [i32; 3])>,
    /// Crank wheels a player turned, and the ticks left in their window; the
    /// expiry writes the stopped class and seeds one settle pass.
    cranking: HashMap<(LevelKey, [i32; 3]), u32>,
}

#[derive(Default)]
struct Mod {
    core: Mutex<Core>,
}

impl Mod {
    fn core(&self) -> MutexGuard<'_, Core> {
        self.core
            .lock()
            .expect("createconnected state lock poisoned")
    }
}

/// One kinetic block read from a state string: its id, axis and speed class.
struct Live {
    name: String,
    axis: Axis,
    speed: SpeedClass,
}

fn parse_state(text: &str) -> Option<Live> {
    let (name, props) = text.split_once('[').unwrap_or((text, ""));
    let props = props.strip_suffix(']').unwrap_or(props);
    let get = |key: &str| -> String {
        props
            .split(',')
            .find_map(|pair| {
                let (k, v) = pair.split_once('=')?;
                (k == key).then(|| v.to_owned())
            })
            .unwrap_or_default()
    };
    let axis = if name == PIN || runtime::is_crank_wheel(name) {
        runtime::axis_property(&get("axis"))
    } else {
        // The large water wheel's 3x3 frame filler states are not kinetic
        // nodes: the parent participates only at extension=false.
        if name == "create_reborn:large_water_wheel" && get("extension") == "true" {
            return None;
        }
        runtime::parent_axis(name, &get("axis"), &get("facing"))?
    };
    Some(Live {
        name: name.to_owned(),
        axis,
        speed: SpeedClass::from_state(&get("speed")),
    })
}

fn read_live(host: &dyn ServerHost, level: LevelRef, pos: [i32; 3]) -> Option<Live> {
    let state = level.block_state(host, pos)?;
    let text = host.block_state_string(state)?;
    parse_state(&text)
}

/// The block-state direction name of a clicked face (`down` … `east`).
fn direction_name(face: mod_api::Direction) -> &'static str {
    use mod_api::Direction::{Down, East, North, South, Up, West};
    match face {
        Down => "down",
        Up => "up",
        North => "north",
        South => "south",
        West => "west",
        East => "east",
    }
}

/// Solves one pin at `pos` from its two live coaxial neighbours
/// (`[positive step, negative step]` along the pin's axis).
fn solve_pin_at(host: &dyn ServerHost, level: LevelRef, pos: [i32; 3]) -> Option<Live> {
    let pin = read_live(host, level, pos)?;
    if pin.name != PIN {
        return None;
    }
    let step = pin.axis.step();
    let neighbour = |sign: i32| -> Option<Neighbour> {
        let at = [
            pos[0] + sign * step[0],
            pos[1] + sign * step[1],
            pos[2] + sign * step[2],
        ];
        read_live(host, level, at).map(|live| Neighbour {
            axis: live.axis,
            speed: live.speed,
        })
    };
    let solved = runtime::solve_pin(pin.axis, [neighbour(1), neighbour(-1)]);
    Some(Live {
        speed: solved,
        ..pin
    })
}

/// The crank wheels' placement part: the game asks it for those blocks only.
#[derive(Clone, Copy, Debug)]
struct CrankPlacement;

/// The rotation axis of every cogwheel-like neighbour of `pos`, in
/// [`runtime::SIDES`] order: our crank wheels and the landed parent cogwheels,
/// read from their `axis` property.
fn cogwheel_neighbours(level: &dyn LevelHost, pos: [i32; 3]) -> [Option<Axis>; 6] {
    let mut axes = [None; 6];
    for (i, (_, step)) in runtime::SIDES.iter().enumerate() {
        let at = [pos[0] + step[0], pos[1] + step[1], pos[2] + step[2]];
        let Some(state) = level.block_state(at) else {
            continue;
        };
        let Some(id) = level.state_block(state) else {
            continue;
        };
        if !runtime::is_cogwheel(id) {
            continue;
        }
        let Some(axis) = level.state_property(state, "axis") else {
            continue;
        };
        axes[i] = Some(runtime::axis_property(axis));
    }
    axes
}

#[mod_api::horizon_part]
impl mod_api::BlockPart for CrankPlacement {
    /// A crank wheel is about to be placed: a neighbouring cogwheel whose
    /// rotation axis differs from the side it sits on prefers that axis, and
    /// the handle side then follows it (upstream's
    /// `CrankWheelBlock.getStateForPlacement` + `getPreferredFacing`); with no
    /// preference, or while sneaking, the clicked face is both the wheel's
    /// rotation axis and the handle side.
    fn state_for_placement(
        &self,
        level: &dyn LevelHost,
        event: &mut mod_api::StateForPlacementEvent<'_>,
    ) -> Option<Option<mod_api::BlockState>> {
        let context = event.context;
        let preferred = if context.sneaking {
            None
        } else {
            let pos = [context.pos.x, context.pos.y, context.pos.z];
            runtime::preferred_axis(cogwheel_neighbours(level, pos))
        };
        let (axis, facing) = match preferred {
            Some(preferred) => {
                let look = runtime::nearest_looking(context.yaw, context.pitch);
                runtime::placement_shape_preferred(preferred, look)
            }
            None => runtime::placement_shape(direction_name(context.face)),
        };
        let state = level.state_with_property(event.state, "facing", facing)?;
        level
            .state_with_property(state, "axis", axis.state())
            .map(Some)
    }
}

#[mod_api::horizon_mod]
impl Hooks for Mod {
    fn register(&self, r: &mut dyn Registrar, _context: &RegistrationContext) {
        // The placement part is attached to our two crank wheels only: the
        // game asks a Part for its own blocks, never for another mod's.
        for block in runtime::CRANK_WHEELS {
            let key = r.block_key(block);
            r.block_part(key, CrankPlacement);
        }
    }

    fn register_commands(&self, _host: &mut dyn ServerHost, event: &mut RegisterCommandsEvent<'_>) {
        event.commands.push(Command::new(
            "ccp speed <x:integer> <y:integer> <z:integer>",
        ));
    }

    /// A committed block change: remember pins, forget broken cranks, and mark
    /// our dimensions for a re-solve at the next pass. Other blocks' changes
    /// are ignored.
    fn block_changed(&self, level: &dyn LevelHost, event: &mut BlockChangedEvent) {
        let new_name = level.state_block(event.new).unwrap_or_default();
        let old_name = level.state_block(event.old).unwrap_or_default();
        let relevant = |name: &str| {
            name == PIN || runtime::is_parent_kinetic(name) || runtime::is_crank_wheel(name)
        };
        if !relevant(new_name) && !relevant(old_name) {
            return;
        }
        let pos = [event.pos.x, event.pos.y, event.pos.z];
        let dimension = event.dimension.key();
        let mut core = self.core();
        if new_name == PIN {
            core.pins.insert((dimension, pos));
        } else if old_name == PIN {
            core.pins.remove(&(dimension, pos));
        }
        if old_name != new_name && runtime::is_crank_wheel(old_name) {
            // A broken or replaced crank stops turning; its window would
            // otherwise write the stopped class into whatever took its place.
            core.cranking.remove(&(dimension, pos));
        }
        core.dirty.insert(dimension);
    }

    /// Start of a running server tick: a new world epoch drops every tracked
    /// pin from the closed world.
    fn server_tick(&self, _host: &mut dyn ServerHost, event: &mut ServerTickEvent<'_>) {
        let ServerTickPhase::ServerTickStart {
            world_running: true,
        } = event.phase
        else {
            return;
        };
        let epoch = event.context.epoch;
        let mut core = self.core();
        if core.epoch != Some(epoch) {
            core.epoch = Some(epoch);
            core.dirty.clear();
            core.pins.clear();
            // Crank windows are deliberately kept across an epoch change: the
            // positions are still drained by the next level ticks (100 at
            // most), so an armed crank cannot stick turned forever in a save.
        }
    }

    /// A player right-clicks a block: a crank wheel is turned, refreshing its
    /// window and writing its forward class; the next pass re-solves the line
    /// with it as a source. Any other block is left to the game.
    fn right_click_block(&self, host: HostSide<'_>, event: &mut RightClickBlockEvent<'_>) -> Flow {
        if event.cancelled {
            return Flow::Continue;
        }
        let HostSide::Server(host) = host else {
            return Flow::Continue;
        };
        // The event hears a click once per hand; one arm per click is enough.
        if event.click.hand != Hand::Main {
            return Flow::Continue;
        }
        let pos = event.click.pos;
        let dimension = event.click.dimension.key();
        let Some(level) = host.level(dimension.id()) else {
            return Flow::Continue;
        };
        let Some(live) = read_live(&*host, level, pos) else {
            return Flow::Continue;
        };
        if !runtime::is_crank_wheel(&live.name) {
            return Flow::Continue;
        }
        {
            let mut core = self.core();
            core.cranking.insert((dimension, pos), runtime::CRANK_TICKS);
            core.dirty.insert(dimension);
        }
        let speed = runtime::crank_speed(runtime::CRANK_TICKS);
        host.set_block_property(pos, "speed", speed.state());
        Flow::Cancel
    }

    /// After this level's tick pass, with the level in place: re-solve every
    /// tracked pin in it and write the speed classes. Our own writes re-enter
    /// `block_changed`, marking the dimension dirty again; the settle pass
    /// then writes nothing (every class already matches) and the loop ends.
    fn level_tick_post(&self, host: HostSide<'_>, event: &mut LevelTickPostEvent) {
        let HostSide::Server(host) = host else {
            return;
        };
        let Some(dimension_id) = event.level.dimension().id(&*host) else {
            return;
        };
        let Ok(dimension) = LevelKey::parse(&dimension_id) else {
            return;
        };
        // Crank-wheel windows tick down once per level tick; an expiry writes
        // the stopped class and seeds one settle pass so the line drains.
        let expired: Vec<[i32; 3]> = {
            let mut core = self.core();
            let mut expired = Vec::new();
            core.cranking.retain(|(dim, pos), remaining| {
                if dim != &dimension {
                    return true;
                }
                match runtime::tick_window(*remaining) {
                    Some(next) => {
                        *remaining = next;
                        true
                    }
                    None => {
                        expired.push(*pos);
                        false
                    }
                }
            });
            if !expired.is_empty() {
                core.dirty.insert(dimension);
            }
            expired
        };
        for pos in expired {
            host.set_block_property(pos, "speed", runtime::crank_speed(0).state());
        }
        let pins: Vec<[i32; 3]> = {
            let mut core = self.core();
            if !core.dirty.contains(&dimension) {
                return;
            }
            core.dirty.remove(&dimension);
            core.pins
                .iter()
                .filter(|(dim, _)| dim == &dimension)
                .map(|(_, pos)| *pos)
                .collect()
        };
        for pos in pins {
            if let Some(solved) = solve_pin_at(&*host, event.level, pos)
                && solved.speed.state() != current_speed(&*host, event.level, pos)
            {
                host.set_block_property(pos, "speed", solved.speed.state());
            }
        }
    }

    /// `/ccp speed <x> <y> <z>`: the exact solved readout for one pin in the
    /// acting player's level. A non-pin position is refused by name, never
    /// answered with a guessed speed.
    fn player_command(
        &self,
        host: &mut dyn ServerHost,
        event: &mut PlayerCommandEvent<'_>,
    ) -> Flow {
        let words: Vec<&str> = event.command.split_whitespace().collect();
        let ["ccp", "speed", x, y, z] = words.as_slice() else {
            return Flow::Continue;
        };
        let (Ok(x), Ok(y), Ok(z)) = (x.parse::<i32>(), y.parse::<i32>(), z.parse::<i32>()) else {
            event.replies.push(Text::literal("ccp speed needs x y z"));
            return Flow::Cancel;
        };
        let pos = [x, y, z];
        let Some(player) = host.player(event.player) else {
            return Flow::Cancel;
        };
        let Some(level) = player.level(&*host) else {
            return Flow::Cancel;
        };
        let Some(solved) = solve_pin_at(&*host, level, pos) else {
            event.replies.push(Text::literal(format!(
                "ccp_speed refused: no shear pin at {x} {y} {z}"
            )));
            return Flow::Cancel;
        };
        event.replies.push(Text::literal(format!(
            "ccp_speed {} at {x} {y} {z} rpm={} class={}",
            solved.name,
            solved.speed.rpm(),
            solved.speed.state()
        )));
        Flow::Cancel
    }
}

fn current_speed(host: &dyn ServerHost, level: LevelRef, pos: [i32; 3]) -> &'static str {
    read_live(host, level, pos)
        .map(|live| live.speed.state())
        .unwrap_or("stop")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_pin_state_parses_axis_and_speed() {
        let live = parse_state("createconnected:shear_pin[axis=z,speed=rev]").expect("pin");
        assert_eq!(live.name, PIN);
        assert_eq!(live.axis, Axis::Z);
        assert_eq!(live.speed, SpeedClass::Rev);
    }

    #[test]
    fn parent_kinetic_states_parse_by_create_reborn_id() {
        let shaft = parse_state("create_reborn:shaft[axis=x,speed=fwd]").expect("shaft");
        assert_eq!(shaft.axis, Axis::X);
        assert_eq!(shaft.speed, SpeedClass::Fwd);
        let motor =
            parse_state("create_reborn:creative_motor[facing=south,speed=stop]").expect("motor");
        assert_eq!(motor.axis, Axis::Z);
    }

    #[test]
    fn a_crank_wheel_state_parses_as_a_kinetic_neighbour() {
        let state = "createconnected:crank_wheel[axis=x,facing=east,speed=fwd]";
        let crank = parse_state(state).expect("crank wheel");
        assert_eq!(crank.axis, Axis::X);
        assert_eq!(crank.speed, SpeedClass::Fwd);
        let state = "createconnected:large_crank_wheel[axis=z,facing=down,speed=stop]";
        let large = parse_state(state).expect("large crank wheel");
        assert_eq!(large.axis, Axis::Z);
        assert_eq!(large.speed, SpeedClass::Stop);
    }

    #[test]
    fn upstream_create_ids_and_vanilla_are_not_kinetics_here() {
        assert!(parse_state("create:shaft[axis=x]").is_none());
        assert!(parse_state("minecraft:iron_block").is_none());
        assert!(parse_state("minecraft:stone").is_none());
    }

    #[test]
    fn every_landed_parent_kinetic_state_parses() {
        let gearbox = parse_state("create_reborn:gearbox[axis=x,speed=fwd]").expect("gearbox");
        assert_eq!(gearbox.axis, Axis::X);
        assert_eq!(gearbox.speed, SpeedClass::Fwd);
        let gauge =
            parse_state("create_reborn:speedometer[facing=up,speed=rev]").expect("speedometer");
        assert_eq!(gauge.axis, Axis::Y);
        assert_eq!(gauge.speed, SpeedClass::Rev);
    }

    #[test]
    fn belt_runs_bind_and_water_wheel_fillers_do_not() {
        let belt = parse_state("create_reborn:belt[axis=x,speed=fwd]").expect("belt run");
        assert_eq!(belt.axis, Axis::X);
        assert_eq!(belt.speed, SpeedClass::Fwd);
        assert!(
            parse_state("create_reborn:large_water_wheel[axis=x,extension=true,speed=fwd]")
                .is_none()
        );
        assert!(
            parse_state("create_reborn:large_water_wheel[axis=x,extension=false,speed=fwd]")
                .is_some()
        );
    }
}
