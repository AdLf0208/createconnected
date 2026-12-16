//! Create: Connected — the one `impl Hooks` at the crate root.
//!
//! Slice 1: the shear pin, a coaxial connector bound to the landed parent
//! surface of `create_reborn` (its `creative_motor`, `shaft` and `cogwheel`
//! blocks, read here by their block-state strings — never upstream `create:`
//! ids). The rules live in [`runtime`] (pure, unit-tested); this module is
//! only the glue:
//!
//! | Hook | When it runs | What the glue does |
//! |---|---|---|
//! | [`Hooks::block_changed`] | a block state was committed | tracks shear pins per dimension and marks the dimension dirty when a pin or a parent kinetic block changes |
//! | [`Hooks::level_tick_post`] | after a level's tick pass, that level in place | re-solves each tracked pin from its two coaxial neighbours and writes the speed class into its `speed` property |
//! | [`Hooks::server_tick`] | start of a running server tick | drops all state when the world epoch changes |
//! | [`Hooks::player_command`] | a player typed `/ccp speed …` | replies with the exact solved state + RPM for one pin |
//!
//! The pin's overstress snap is not wired: the parent solver carries speed
//! only, with no stress/capacity model to snap against (recorded in
//! `notes.md` as `blocked(parent-surface: create_reborn stress model)`).
use std::collections::HashSet;
use std::sync::{Mutex, MutexGuard};

use mod_api::{
    self, BlockChangedEvent, Command, Flow, Hooks, HostSide, LevelHost, LevelKey, LevelRef,
    LevelTickPostEvent, PlayerCommandEvent, RegisterCommandsEvent, Registrar, RegistrationContext,
    ServerHost, ServerTickEvent, ServerTickPhase, Text, WorldEpoch,
};

pub mod runtime;

use runtime::{Axis, Neighbour, SpeedClass};

const PIN: &str = "createconnected:shear_pin";
/// Landed parent blocks whose rotation a pin can carry (wiring correction:
/// parent surface is `create_reborn` as landed, never upstream `create:`).
const PARENT_KINETIC: [&str; 3] = [
    "create_reborn:shaft",
    "create_reborn:cogwheel",
    "create_reborn:creative_motor",
];

#[derive(Default)]
struct Core {
    epoch: Option<WorldEpoch>,
    /// Dimensions that changed under us and owe a re-solve at the next pass.
    dirty: HashSet<LevelKey>,
    /// Shear pins seen per dimension, as `(dimension, pos)`.
    pins: HashSet<(LevelKey, [i32; 3])>,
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
    let axis = match name {
        PIN | "create_reborn:shaft" | "create_reborn:cogwheel" => match get("axis").as_str() {
            "x" => Axis::X,
            "z" => Axis::Z,
            _ => Axis::Y,
        },
        "create_reborn:creative_motor" => match get("facing").as_str() {
            "east" | "west" => Axis::X,
            "north" | "south" => Axis::Z,
            _ => Axis::Y,
        },
        _ => return None,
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

#[mod_api::horizon_mod]
impl Hooks for Mod {
    fn register(&self, _r: &mut dyn Registrar, _context: &RegistrationContext) {}

    fn register_commands(&self, _host: &mut dyn ServerHost, event: &mut RegisterCommandsEvent<'_>) {
        event.commands.push(Command::new(
            "ccp speed <x:integer> <y:integer> <z:integer>",
        ));
    }

    /// A committed block change: remember pins, and mark our dimensions for a
    /// re-solve at the next pass. Other blocks' changes are ignored.
    fn block_changed(&self, level: &dyn LevelHost, event: &mut BlockChangedEvent) {
        let new_name = level.state_block(event.new).unwrap_or_default();
        let old_name = level.state_block(event.old).unwrap_or_default();
        let relevant = |name: &str| name == PIN || PARENT_KINETIC.contains(&name);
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
        }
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
    fn upstream_create_ids_and_vanilla_are_not_kinetics_here() {
        assert!(parse_state("create:shaft[axis=x]").is_none());
        assert!(parse_state("minecraft:iron_block").is_none());
        assert!(parse_state("minecraft:stone").is_none());
    }
}
