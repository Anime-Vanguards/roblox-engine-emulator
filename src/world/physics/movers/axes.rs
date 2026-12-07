//! Scalar rows use the driven body's velocity minus the reference body's velocity.
use glam::{Mat3, Vec3};
use super::super::rows::{BodyId, Jacobian, Row, Step};
use super::super::collide::Pose;

#[derive(Clone, Copy)]
pub(super) struct End {
    pub body: BodyId,
    pub pose: Pose,
    pub centre: Vec3,
    pub linear: Vec3,
    pub spin: Vec3,
}

impl End {
    fn point_speed(self, arm: Vec3) -> Vec3 { self.linear + self.spin.cross(arm) }
}

#[derive(Clone, Copy)]
pub(super) struct Pair {
    pub driven: End,
    pub reference: Option<End>,
}

#[derive(Clone, Copy, PartialEq)]
pub(super) enum Frame { World, First, Second }

impl Frame {
    pub fn basis(self, pair: Pair) -> Mat3 {
        match self {
            Self::World => Mat3::IDENTITY,
            Self::First => pair.driven.pose.rot,
            Self::Second => pair.reference.map_or(Mat3::IDENTITY, |end| end.pose.rot),
        }
    }
}

#[derive(Clone, Copy)]
pub(super) enum At { Centre, Points, Angular, LineOfSight(Vec3) }

#[derive(Clone, Copy)]
pub(super) struct Axes {
    pub pair: Pair,
    pub at: At,
    pub reaction: bool,
}

impl Axes {
    fn offset(&self, end: End) -> Vec3 {
        if matches!(self.at, At::Points | At::LineOfSight(_)) { end.pose.pos - end.centre } else { Vec3::ZERO }
    }

    fn speed(&self, end: End, driven: bool) -> Vec3 {
        match self.at {
            At::Angular => end.spin,
            At::LineOfSight(sight) => {
                let pivot_spin = if driven { end.spin } else { Vec3::ZERO };
                pivot_spin + sight.cross(end.point_speed(self.offset(end)))
            }
            _ => end.point_speed(self.offset(end)),
        }
    }

    pub fn relative_speed(&self) -> Vec3 {
        self.speed(self.pair.driven, true) - self.pair.reference.map_or(Vec3::ZERO, |end| self.speed(end, false))
    }

    pub fn row(&self, axis: Vec3, target: f32, bounds: [f32; 2]) -> Row {
        let a = self.pair.driven;
        let jacobian = |end: End, axis: Vec3, driven: bool| match self.at {
            At::Angular => Jacobian { linear: Vec3::ZERO, angular: axis },
            At::LineOfSight(sight) => {
                let linear = axis.cross(sight);
                let angular = if driven { axis } else { Vec3::ZERO };
                Jacobian { linear, angular: angular + self.offset(end).cross(linear) }
            }
            _ => Jacobian { linear: axis, angular: self.offset(end).cross(axis) },
        };
        let Some(b) = self.pair.reference else { return Row::single(a.body, jacobian(a, axis, true), target, bounds) };
        if self.reaction && matches!(self.at, At::Centre | At::Points) {
            return Row::point([b.body, a.body], [self.offset(b), self.offset(a)], axis, target, bounds);
        }
        let mut row = Row::single(a.body, jacobian(a, axis, true), target, bounds);
        row.bodies[1] = b.body;
        if self.reaction {
            row.jacobian[1] = jacobian(b, -axis, false);
        } else {
            // The moving reference sets a relative target but receives no impulse. Keep its body for wake propagation.
            row.target += axis.dot(self.speed(b, false));
        }
        row
    }

    pub fn apply(&self, rows: &mut Vec<Row>, impulse: Vec3) {
        let magnitude = impulse.length();
        if magnitude > 0.0 && magnitude.is_finite() {
            rows.push(self.row(impulse / magnitude, 0.0, [magnitude, magnitude]));
        }
    }

    /// A mover force's impulse: a fixed-impulse row marked `Row::applied`.
    pub fn apply_force(&self, rows: &mut Vec<Row>, impulse: Vec3) {
        let start = rows.len();
        self.apply(rows, impulse);
        for row in &mut rows[start..] { row.applied = true; }
    }
}

#[derive(Clone, Copy)]
pub(super) enum Limit { Magnitude(f32), PerAxis(Vec3), Unlimited }

impl Limit {
    pub fn drive(self, step: &Step<'_>, rows: &mut Vec<Row>, motion: Axes, axes: &[Vec3], targets: Vec3, dt: f32) {
        let start = rows.len();
        for (i, &axis) in axes.iter().enumerate() {
            let force = match self {
                Self::Magnitude(x) => x,
                Self::PerAxis(v) => v[i],
                Self::Unlimited => f32::INFINITY,
            };
            let cap = force.max(0.0) * dt;
            if cap > 0.0 && axis.is_finite() && axis != Vec3::ZERO && targets[i].is_finite() {
                rows.push(motion.row(axis, targets[i], [-cap, cap]));
            }
        }
        if let Self::Magnitude(force) = self && force.is_finite() && rows.len() - start > 1 {
            step.limit_magnitude(rows, start, force * dt);
        }
    }
}

pub(super) fn columns(basis: Mat3) -> [Vec3; 3] { [basis.x_axis, basis.y_axis, basis.z_axis] }
