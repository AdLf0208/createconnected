//! Pure connector rules for the shear pin (slices 1–2).
//!
//! A shear pin is a single-use coaxial connector: seated in a kinetic line it
//! carries the rotation of a coaxial neighbour straight through, like a shaft
//! segment. The glue reads the two neighbours along the pin's axis (parent
//! `create_reborn` blocks or another shear pin) into [`Neighbour`]s and calls
//! [`solve_pin`]; the result is written back as the pin's `speed` class.
//!
//! Slice-2 binds every landed `create_reborn` kinetic node: axial nodes and
//! belt/chain runs by their `axis` property, dispenser-template nodes by
//! their `facing` (the parent's 3x3 water-wheel frame fillers excluded).
//!
//! Simplifications recorded in `notes.md`: only the first coaxial neighbour
//! (positive step first) decides when both sides disagree, and the overstress
//! snap is absent — the parent solver carries speed only, no stress/capacity
//! model exists to snap against.

/// The direction a connector lies along.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Axis {
    X,
    Y,
    Z,
}

impl Axis {
    /// The unit step along this axis in the positive direction.
    #[must_use]
    pub const fn step(self) -> [i32; 3] {
        match self {
            Axis::X => [1, 0, 0],
            Axis::Y => [0, 1, 0],
            Axis::Z => [0, 0, 1],
        }
    }

    /// Whether `dir` (a unit step) lies along this axis, either way round.
    #[must_use]
    pub const fn contains(self, dir: [i32; 3]) -> bool {
        match self {
            Axis::X => (dir[0] == 1 || dir[0] == -1) && dir[1] == 0 && dir[2] == 0,
            Axis::Y => dir[0] == 0 && (dir[1] == 1 || dir[1] == -1) && dir[2] == 0,
            Axis::Z => dir[0] == 0 && dir[1] == 0 && (dir[2] == 1 || dir[2] == -1),
        }
    }

    /// The block-state `axis` value for this axis.
    #[must_use]
    pub const fn state(self) -> &'static str {
        match self {
            Axis::X => "x",
            Axis::Y => "y",
            Axis::Z => "z",
        }
    }
}

/// Rotation speed class, mirroring the parent `create_reborn` block states
/// (`speed=rev|stop|fwd`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SpeedClass {
    Rev,
    Stop,
    Fwd,
}

impl SpeedClass {
    /// RPM this class carries. Mirrors the parent motor's output magnitude
    /// (create_reborn `MOTOR_RPM = 32`); the pin only ever mirrors a
    /// neighbour's class, never introduces a speed of its own.
    #[must_use]
    pub const fn rpm(self) -> i64 {
        match self {
            SpeedClass::Rev => -32,
            SpeedClass::Stop => 0,
            SpeedClass::Fwd => 32,
        }
    }

    /// Parses a block-state `speed` value; anything else is stopped.
    #[must_use]
    pub fn from_state(value: &str) -> Self {
        match value {
            "fwd" => SpeedClass::Fwd,
            "rev" => SpeedClass::Rev,
            _ => SpeedClass::Stop,
        }
    }

    /// The block-state value for this class.
    #[must_use]
    pub const fn state(self) -> &'static str {
        match self {
            SpeedClass::Rev => "rev",
            SpeedClass::Stop => "stop",
            SpeedClass::Fwd => "fwd",
        }
    }
}

/// Our own crank-wheel blocks: player-driven kinetic sources on the parent
/// `create_reborn:hand_crank` surface.
pub const CRANK_WHEELS: [&str; 2] = [
    "createconnected:crank_wheel",
    "createconnected:large_crank_wheel",
];

/// How long a crank wheel keeps turning after the last click, in ticks.
/// Port constant: upstream turns while the button is held; one click is one
/// interaction here, so each click refreshes this window and the wheel stops
/// shortly after release (the parent hand crank uses the same 100).
pub const CRANK_TICKS: u32 = 100;

/// Whether `id` is one of our crank wheels.
#[must_use]
pub fn is_crank_wheel(id: &str) -> bool {
    CRANK_WHEELS.contains(&id)
}

/// The speed class a crank wheel carries with `remaining` ticks left in its
/// turn window: forward while it still turns, stopped at zero. The parent
/// hand crank seeds at its motor magnitude (32 rpm); the wheel mirrors that.
#[must_use]
pub const fn crank_speed(remaining: u32) -> SpeedClass {
    if remaining > 0 {
        SpeedClass::Fwd
    } else {
        SpeedClass::Stop
    }
}

/// One tick of a turn window: the remaining ticks while it still turns,
/// `None` at expiry.
#[must_use]
pub const fn tick_window(remaining: u32) -> Option<u32> {
    let next = remaining.saturating_sub(1);
    if next == 0 { None } else { Some(next) }
}

/// Landed `create_reborn` kinetic blocks whose `axis` property is their
/// rotation axis: a shear pin seated coaxially to any of them carries it.
pub const AXIAL_PARENT: [&str; 15] = [
    "create_reborn:shaft",
    "create_reborn:cogwheel",
    "create_reborn:large_cogwheel",
    "create_reborn:andesite_encased_shaft",
    "create_reborn:brass_encased_shaft",
    "create_reborn:metal_girder_encased_shaft",
    "create_reborn:andesite_encased_large_cogwheel",
    "create_reborn:brass_encased_large_cogwheel",
    "create_reborn:andesite_encased_cogwheel",
    "create_reborn:brass_encased_cogwheel",
    "create_reborn:clutch",
    "create_reborn:gearshift",
    "create_reborn:gearbox",
    "create_reborn:sequenced_gearshift",
    "create_reborn:large_water_wheel",
];

/// Landed `create_reborn` kinetic blocks whose rotation axis is derived from
/// `facing`, exactly as the parent reads them (its motor, crank, wheels, gauges).
pub const FACING_PARENT: [&str; 5] = [
    "create_reborn:creative_motor",
    "create_reborn:hand_crank",
    "create_reborn:water_wheel",
    "create_reborn:speedometer",
    "create_reborn:stressometer",
];

/// Landed `create_reborn` kinetic blocks whose `axis` property is a belt or
/// chain **run**: the parent carries speed along that run into a shaft at its
/// end, so a pin seated coaxially at the end mirrors it like any axial node.
pub const RUN_AXIS_PARENT: [&str; 3] = [
    "create_reborn:belt",
    "create_reborn:encased_chain_drive",
    "create_reborn:adjustable_chain_gearshift",
];

/// The rotation axis named by a block-state `axis` property (x, y, else z).
#[must_use]
pub fn axis_property(value: &str) -> Axis {
    match value {
        "x" => Axis::X,
        "y" => Axis::Y,
        _ => Axis::Z,
    }
}

/// The rotation axis named by a block-state `facing` property, as the parent
/// derives it (east/west x, up/down y, else z).
#[must_use]
pub fn axis_facing(value: &str) -> Axis {
    match value {
        "east" | "west" => Axis::X,
        "up" | "down" => Axis::Y,
        _ => Axis::Z,
    }
}

/// The axis a direction name lies along (east/west x, up/down y, north/south z).
#[must_use]
pub fn axis_of(direction: &str) -> Axis {
    match direction {
        "east" | "west" => Axis::X,
        "up" | "down" => Axis::Y,
        _ => Axis::Z,
    }
}

/// The six sides of a placement position in vanilla's `Direction.values`
/// order (down, up, north, south, west, east), with their unit steps: upstream's
/// `getPreferredFacing` scans neighbours in exactly this order.
pub const SIDES: [(&str, [i32; 3]); 6] = [
    ("down", [0, -1, 0]),
    ("up", [0, 1, 0]),
    ("north", [0, 0, -1]),
    ("south", [0, 0, 1]),
    ("west", [-1, 0, 0]),
    ("east", [1, 0, 0]),
];

/// Blocks upstream treats as `ICogWheel`: every landed parent cogwheel plus our
/// own crank wheels (`CrankWheelBlock implements ICogWheel`). Their rotation
/// axis is their `axis` property.
pub const COGWHEELS: [&str; 8] = [
    "create_reborn:cogwheel",
    "create_reborn:large_cogwheel",
    "create_reborn:andesite_encased_cogwheel",
    "create_reborn:brass_encased_cogwheel",
    "create_reborn:andesite_encased_large_cogwheel",
    "create_reborn:brass_encased_large_cogwheel",
    "createconnected:crank_wheel",
    "createconnected:large_crank_wheel",
];

/// Whether `id` is a cogwheel-like block for the preferred-axis scan.
#[must_use]
pub fn is_cogwheel(id: &str) -> bool {
    COGWHEELS.contains(&id)
}

/// The nearest looking direction for a player rotation, as
/// `Direction.orderedByNearest(player)[0]` (pitch positive is down).
#[must_use]
pub fn nearest_looking(yaw: f32, pitch: f32) -> &'static str {
    // Horizon's own reading of `Direction.orderedByNearest` at this pin
    // (`horizon-world/src/level/place.rs`): the view vector's absolute
    // components, the horizontal pair first, then vanilla's tie order.
    let yaw = -f64::from(yaw) * (std::f64::consts::PI / 180.0);
    let pitch = f64::from(pitch) * (std::f64::consts::PI / 180.0);
    let (yaw_sin, yaw_cos) = (yaw.sin(), yaw.cos());
    let (pitch_sin, pitch_cos) = (pitch.sin(), pitch.cos());
    let horizontal = (yaw_sin.abs(), yaw_cos.abs());
    let vertical = pitch_sin.abs();
    let (x, z) = (horizontal.0 * pitch_cos, horizontal.1 * pitch_cos);
    let along_x = if yaw_sin > 0.0 { "east" } else { "west" };
    let along_y = if pitch_sin < 0.0 { "up" } else { "down" };
    let along_z = if yaw_cos > 0.0 { "south" } else { "north" };
    if horizontal.0 > horizontal.1 {
        if vertical > x { along_y } else { along_x }
    } else if vertical > z {
        along_y
    } else {
        along_z
    }
}

/// The direction along `axis` whose axis direction is the opposite of `look`'s:
/// upstream `Direction.fromAxisAndDirection(axis,
/// nearestLookingDirection.getOpposite().getAxisDirection())`.
#[must_use]
pub fn facing_opposite(axis: Axis, look: &str) -> &'static str {
    // `AxisDirection` is positive for east/up/south, negative otherwise; the
    // answer takes the opposite sign along the preferred axis.
    let positive_look = matches!(look, "east" | "up" | "south");
    match (axis, positive_look) {
        (Axis::X, true) => "west",
        (Axis::X, false) => "east",
        (Axis::Y, true) => "down",
        (Axis::Y, false) => "up",
        (Axis::Z, true) => "north",
        (Axis::Z, false) => "south",
    }
}

/// Upstream `getPreferredFacing` over six neighbours in [`SIDES`] order: a
/// cogwheel whose rotation axis differs from the side it sits on prefers that
/// axis; two different axes cancel; a cogwheel coaxial with its side is
/// ignored. `None` keeps the clicked face.
#[must_use]
pub fn preferred_axis(neighbours: [Option<Axis>; 6]) -> Option<Axis> {
    let mut preferred = None;
    for (candidate, (side, _)) in neighbours.into_iter().zip(SIDES) {
        let Some(rotation) = candidate else {
            continue;
        };
        if rotation == axis_of(side) {
            continue;
        }
        match preferred {
            Some(seen) if seen != rotation => return None,
            _ => preferred = Some(rotation),
        }
    }
    preferred
}

/// The `(axis, facing)` a crank wheel takes when a neighbour preferred `axis`:
/// the handle side is the direction along it opposite the nearest look.
#[must_use]
pub fn placement_shape_preferred(preferred: Axis, look: &str) -> (Axis, &'static str) {
    (preferred, facing_opposite(preferred, look))
}

/// The `(axis, facing)` a crank wheel is placed in: the clicked face is both
/// the wheel's rotation axis and the handle side, as upstream's
/// `CrankWheelBlock.getStateForPlacement` answers when no cogwheel neighbour
/// prefers another axis. An unknown face falls back to the declared default
/// (`axis=y`, `facing=north`).
#[must_use]
pub fn placement_shape(clicked: &str) -> (Axis, &'static str) {
    match clicked {
        "down" => (Axis::Y, "down"),
        "up" => (Axis::Y, "up"),
        "north" => (Axis::Z, "north"),
        "south" => (Axis::Z, "south"),
        "west" => (Axis::X, "west"),
        "east" => (Axis::X, "east"),
        _ => (Axis::Y, "north"),
    }
}

/// The rotation axis a landed parent `create_reborn` kinetic block reports:
/// the `axis` property for axial nodes and for belt/chain runs (the parent
/// carries speed along the run), the `facing`-derived axis for the
/// dispenser-template nodes (motor, crank, wheels, gauges), and `None` for
/// any non-kinetic id.
///
/// This is the parent's own reading (`ports/create_reborn` `parse_state`),
/// mirrored here; the port binds to the parent ids, never upstream `create:`.
#[must_use]
pub fn parent_axis(id: &str, axis: &str, facing: &str) -> Option<Axis> {
    if AXIAL_PARENT.contains(&id) || RUN_AXIS_PARENT.contains(&id) {
        Some(axis_property(axis))
    } else if FACING_PARENT.contains(&id) {
        Some(axis_facing(facing))
    } else {
        None
    }
}

/// Whether `id` is any landed parent kinetic block, run-axis forms included:
/// those never drive a pin but a change to one still warrants a re-solve.
#[must_use]
pub fn is_parent_kinetic(id: &str) -> bool {
    AXIAL_PARENT.contains(&id) || FACING_PARENT.contains(&id) || RUN_AXIS_PARENT.contains(&id)
}

/// One kinetic neighbour seated at a pin's end, in `solve_pin` input order
/// `[positive step, negative step]`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Neighbour {
    pub axis: Axis,
    pub speed: SpeedClass,
}

/// The speed class a shear pin seated along `axis` carries into the line:
/// the first coaxial neighbour's class (positive step first), or `Stop` when
/// neither end is a coaxial kinetic neighbour.
#[must_use]
pub fn solve_pin(axis: Axis, neighbours: [Option<Neighbour>; 2]) -> SpeedClass {
    for neighbour in neighbours.into_iter().flatten() {
        if neighbour.axis == axis {
            return neighbour.speed;
        }
    }
    SpeedClass::Stop
}

#[cfg(test)]
mod tests {
    use super::*;

    fn nb(axis: Axis, speed: SpeedClass) -> Option<Neighbour> {
        Some(Neighbour { axis, speed })
    }

    #[test]
    fn a_coaxial_forward_neighbour_drives_the_pin_forward() {
        let got = solve_pin(Axis::X, [nb(Axis::X, SpeedClass::Fwd), None]);
        assert_eq!(got, SpeedClass::Fwd, "pin on x with fwd shaft at +x");
    }

    #[test]
    fn a_coaxial_reverse_neighbour_on_the_negative_side_drives_it_reverse() {
        let got = solve_pin(Axis::X, [None, nb(Axis::X, SpeedClass::Rev)]);
        assert_eq!(got, SpeedClass::Rev, "pin on x with rev shaft at -x");
    }

    #[test]
    fn a_perpendicular_neighbour_never_drives_the_pin() {
        let got = solve_pin(
            Axis::X,
            [nb(Axis::Z, SpeedClass::Fwd), nb(Axis::Y, SpeedClass::Rev)],
        );
        assert_eq!(got, SpeedClass::Stop, "side neighbours do not connect");
    }

    #[test]
    fn a_pin_with_no_neighbours_is_stopped() {
        assert_eq!(solve_pin(Axis::Y, [None, None]), SpeedClass::Stop);
    }

    #[test]
    fn the_positive_step_wins_when_both_sides_disagree() {
        let got = solve_pin(
            Axis::Z,
            [nb(Axis::Z, SpeedClass::Rev), nb(Axis::Z, SpeedClass::Fwd)],
        );
        assert_eq!(got, SpeedClass::Rev, "recorded first-wins simplification");
    }

    #[test]
    fn a_stopped_coaxial_neighbour_leaves_the_pin_stopped() {
        let got = solve_pin(Axis::X, [nb(Axis::X, SpeedClass::Stop), None]);
        assert_eq!(got, SpeedClass::Stop);
    }

    #[test]
    fn speed_classes_carry_the_parent_rpm_magnitude() {
        assert_eq!(SpeedClass::Fwd.rpm(), 32);
        assert_eq!(SpeedClass::Stop.rpm(), 0);
        assert_eq!(SpeedClass::Rev.rpm(), -32);
        assert_eq!(SpeedClass::from_state("fwd"), SpeedClass::Fwd);
        assert_eq!(SpeedClass::from_state("rev"), SpeedClass::Rev);
        assert_eq!(SpeedClass::from_state("anything"), SpeedClass::Stop);
        assert_eq!(SpeedClass::Fwd.state(), "fwd");
    }

    #[test]
    fn axes_report_their_steps_and_membership() {
        assert_eq!(Axis::X.step(), [1, 0, 0]);
        assert_eq!(Axis::Y.step(), [0, 1, 0]);
        assert_eq!(Axis::Z.step(), [0, 0, 1]);
        assert!(Axis::X.contains([-1, 0, 0]));
        assert!(!Axis::X.contains([0, 1, 0]));
        assert!(Axis::Z.contains([0, 0, -1]));
    }

    #[test]
    fn the_pin_binds_every_landed_parent_kinetic_block() {
        for id in AXIAL_PARENT {
            assert_eq!(
                parent_axis(id, "y", ""),
                Some(Axis::Y),
                "{id} reads its axis property"
            );
        }
        for id in FACING_PARENT {
            assert_eq!(
                parent_axis(id, "", "west"),
                Some(Axis::X),
                "{id} reads facing west as x"
            );
        }
        for id in RUN_AXIS_PARENT {
            assert_eq!(
                parent_axis(id, "x", "west"),
                Some(Axis::X),
                "{id} runs along its axis and carries speed there"
            );
        }
    }

    #[test]
    fn a_turned_crank_wheel_carries_forward_and_an_idle_one_stops() {
        assert_eq!(
            crank_speed(CRANK_TICKS),
            SpeedClass::Fwd,
            "a turned crank drives"
        );
        assert_eq!(
            crank_speed(CRANK_TICKS).rpm(),
            32,
            "the parent hand-crank magnitude"
        );
        assert_eq!(
            crank_speed(0),
            SpeedClass::Stop,
            "an expired window does not"
        );
    }

    #[test]
    fn both_crank_wheels_are_recognised_and_other_blocks_are_not() {
        assert!(is_crank_wheel("createconnected:crank_wheel"));
        assert!(is_crank_wheel("createconnected:large_crank_wheel"));
        assert!(!is_crank_wheel("createconnected:shear_pin"));
        assert!(!is_crank_wheel("create_reborn:cogwheel"));
    }

    #[test]
    fn the_turn_window_ticks_down_and_expires() {
        assert_eq!(tick_window(CRANK_TICKS), Some(CRANK_TICKS - 1));
        assert_eq!(tick_window(2), Some(1));
        assert_eq!(tick_window(1), None);
        assert_eq!(tick_window(0), None);
    }

    #[test]
    fn facings_map_to_the_parents_axes() {
        assert_eq!(axis_facing("east"), Axis::X);
        assert_eq!(axis_facing("west"), Axis::X);
        assert_eq!(axis_facing("up"), Axis::Y);
        assert_eq!(axis_facing("down"), Axis::Y);
        assert_eq!(axis_facing("north"), Axis::Z);
        assert_eq!(axis_facing("south"), Axis::Z);
    }

    #[test]
    fn only_landed_parent_kinetics_are_recognised() {
        assert!(is_parent_kinetic("create_reborn:gearbox"));
        assert!(is_parent_kinetic("create_reborn:belt"));
        assert!(!is_parent_kinetic("create_reborn:andesite_casing"));
        assert!(!is_parent_kinetic("create:shaft"));
    }

    #[test]
    fn a_clicked_face_sets_the_wheels_axis_and_handle_side() {
        for (face, axis) in [
            ("east", Axis::X),
            ("west", Axis::X),
            ("up", Axis::Y),
            ("down", Axis::Y),
            ("north", Axis::Z),
            ("south", Axis::Z),
        ] {
            assert_eq!(placement_shape(face), (axis, face), "{face}");
        }
    }

    #[test]
    fn the_handle_side_lies_along_the_wheels_axis() {
        for face in ["down", "up", "north", "south", "west", "east"] {
            let (axis, facing) = placement_shape(face);
            assert_eq!(axis_of(facing), axis, "{facing} must lie along {axis:?}");
            assert_eq!(axis_of(face), axis, "{face} names the same axis");
        }
    }

    #[test]
    fn a_neighbouring_cogwheel_prefers_its_axis_over_the_clicked_side() {
        // Clicked east face (support to the west) beside a cogwheel rotating
        // around y: the handle side follows y, not the clicked side's x.
        let neighbours = [None, None, None, None, Some(Axis::Y), None];
        assert_eq!(preferred_axis(neighbours), Some(Axis::Y));
        assert_eq!(
            placement_shape_preferred(Axis::Y, "west"),
            (Axis::Y, "up"),
            "looking west, the handle side on y is up"
        );
        // Without a cogwheel the clicked face decides, as in slice 5.
        assert_eq!(preferred_axis([None; 6]), None);
        assert_eq!(placement_shape("east"), (Axis::X, "east"));
    }

    #[test]
    fn the_preferred_handle_side_is_opposite_the_nearest_look_direction() {
        assert_eq!(facing_opposite(Axis::Y, "west"), "up");
        assert_eq!(facing_opposite(Axis::Y, "down"), "up");
        assert_eq!(facing_opposite(Axis::Y, "up"), "down");
        assert_eq!(facing_opposite(Axis::X, "east"), "west");
        assert_eq!(facing_opposite(Axis::X, "north"), "east");
        assert_eq!(facing_opposite(Axis::Z, "north"), "south");
        assert_eq!(facing_opposite(Axis::Z, "up"), "north");
    }

    #[test]
    fn two_cogwheels_on_different_axes_cancel_the_preference() {
        // Both sit on x-facing sides, so neither is coaxial with its side:
        // west reports z, east reports y -> two different axes cancel.
        let conflicting = [None, None, None, None, Some(Axis::Z), Some(Axis::Y)];
        assert_eq!(preferred_axis(conflicting), None);
        let agreeing = [None, None, None, None, Some(Axis::Y), Some(Axis::Y)];
        assert_eq!(preferred_axis(agreeing), Some(Axis::Y));
    }

    #[test]
    fn a_cogwheel_coaxial_with_its_side_prefers_nothing() {
        // The west side lies on x: a cogwheel rotating around x is ignored.
        assert_eq!(
            preferred_axis([None, None, None, None, Some(Axis::X), None]),
            None
        );
        // The up side lies on y, same rule.
        assert_eq!(
            preferred_axis([None, Some(Axis::Y), None, None, None, None]),
            None
        );
    }

    #[test]
    fn the_nearest_looking_direction_snaps_to_the_dominant_axis() {
        assert_eq!(nearest_looking(0.0, 0.0), "south");
        assert_eq!(nearest_looking(90.0, 0.0), "west");
        assert_eq!(nearest_looking(180.0, 0.0), "north");
        assert_eq!(nearest_looking(-90.0, 0.0), "east");
        assert_eq!(nearest_looking(0.0, -90.0), "up");
        assert_eq!(nearest_looking(0.0, 90.0), "down");
        assert_eq!(nearest_looking(30.0, 0.0), "south");
    }

    #[test]
    fn only_cogwheel_blocks_count_for_the_preference() {
        assert!(is_cogwheel("create_reborn:cogwheel"));
        assert!(is_cogwheel("create_reborn:large_cogwheel"));
        assert!(is_cogwheel("createconnected:crank_wheel"));
        assert!(is_cogwheel("createconnected:large_crank_wheel"));
        assert!(!is_cogwheel("create_reborn:shaft"));
        assert!(!is_cogwheel("create_reborn:gearbox"));
    }
}
