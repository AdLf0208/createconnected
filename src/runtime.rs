//! Pure connector rules for the shear pin (slice 1).
//!
//! A shear pin is a single-use coaxial connector: seated in a kinetic line it
//! carries the rotation of a coaxial neighbour straight through, like a shaft
//! segment. The glue reads the two neighbours along the pin's axis (parent
//! `create_reborn` blocks or another shear pin) into [`Neighbour`]s and calls
//! [`solve_pin`]; the result is written back as the pin's `speed` class.
//!
//! Slice-1 simplifications, recorded in `notes.md`: only the first coaxial
//! neighbour (positive step first) decides when both sides disagree, and the
//! overstress snap is absent — the parent solver carries speed only, no
//! stress/capacity model exists to snap against.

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
}
