use std::cmp::Reverse;
use glam::{Mat3, Vec3};
use super::ldl::{Direct, SymbolPool};
use super::{Substep, body::{Bodies, Velocities}, broad::Pair, collide::{Manifold, Shape, collide}, contact::{Cache, Contacts, Impulse}, island::Islands, parallel, rows::{Jacobian, Row}};

// The contact shell and PGS sweep count are solver parameters. Separated points enforce a non-crossing velocity.
pub(super) const MARGIN: f32 = 0.0;
// Studio 0.747: overlaps from 0.001 to 8 studs resolve to min(initial depth, 0.05) at zero gravity.
pub(super) const SLOP: f32 = 0.05;
// Studio 0.747 overlap: over starting depths of 0.1–8 studs, one recovery retains 0.335 of the excess.
const RECOVERY: f32 = 1.0 - 0.335;
// Ten ordinary 60 Hz impacts in two seed/ball-drop takes recovered this fraction of the excess.
const COARSE_RECOVERY: f32 = 0.942305;
const SWEEPS: usize = 12;
const POSITION_SWEEPS: usize = 4;
// Studio 0.747 rebound-threshold: at four elasticities a ball against a face rebounds at 1.000, never at 0.999 studs/s.
const BOUNCE_SPEED: f32 = 1.0;
const CONTACT_COMPLIANCE: f32 = 1.0 / 999.0;

const DYN_A: u8 = 1;
const DYN_B: u8 = 2;
const ZERO_A: u8 = 4;
const ZERO_B: u8 = 8;
const MODE_A_ONLY: u8 = DYN_A | ZERO_B;
const MODE_B_ONLY: u8 = ZERO_A | DYN_B;
const MODE_BOTH_DYN: u8 = DYN_A | DYN_B;
const UNVERIFIED: u32 = u32::MAX;
const ROW_GATE_THRESHOLD: usize = 16;

fn contact_speed(closing: f32, gravity_step: f32, elasticity: f32) -> f32 {
    // Studio 0.747 rebound-cutoff and seed/ball-drop: a centered contact retains 0.001 of the
    // incoming speed after gravity. The elastic impulse uses the speed before the gravity update.
    restitution_target(closing, closing - gravity_step, elasticity)
}

fn restitution_target(closing: f32, before: f32, elasticity: f32) -> f32 {
    let residual = 0.001 * closing.min(0.0);
    if before <= -BOUNCE_SPEED { residual - 0.999 * elasticity * before } else { residual }
}

#[inline]
fn compliant_delta(error: f32, impulse: f32, softness: f32) -> f32 {
    if softness == 0.0 { error } else { error - softness * impulse }
}

#[inline]
fn softened_mass(mass: f32, fraction: f32) -> (f32, f32) {
    if fraction > 0.0 && fraction.is_finite() && mass > 0.0 {
        let softness = fraction / mass;
        ((mass.recip() + softness).recip(), softness)
    } else { (mass, 0.0) }
}

pub(super) struct ExternalEquation {
    pub(super) row: Row,
    pub(super) response: [Jacobian; 2],
    mass: f32,
    flags: u8,
    pub(super) softness: f32,
    pub(super) mobile: [bool; 2],
    pub(super) root: crate::InstanceId,
    pub(super) dt: f32,
    pub(super) position_impulse: f32,
    position_response: PositionResponse,
}

#[derive(Clone, Copy)]
enum PositionResponse {
    Physical([f32; 2]),
    Joint { scales: [f32; 2], mass: f32, softness: f32 },
}

impl ExternalEquation {
    pub(super) fn new(mut row: Row, bodies: &Bodies, dt: f32) -> Self {
        row.position_target = row.position_target.filter(|target| target.is_finite());
        let [a, b] = row.bodies;
        let dyn_a = bodies.inv_mass[a] != 0.0;
        let dyn_b = bodies.inv_mass[b] != 0.0 && a != b;
        let mut flags = 0u8;
        let mut response = [Jacobian::default(); 2];
        let mut denominator = 0.0;
        if dyn_a {
            flags |= DYN_A;
            response[0] = Jacobian {
                linear: row.jacobian[0].linear * bodies.inv_mass[a],
                angular: bodies.inv_inertia[a] * row.jacobian[0].angular,
            };
            denominator += row.jacobian[0].linear.dot(response[0].linear) + row.jacobian[0].angular.dot(response[0].angular);
        } else if !(row.jacobian[0].linear.is_finite() && row.jacobian[0].angular.is_finite()) {
            denominator += f32::NAN;
        } else if bodies.velocity.linear[a] == Vec3::ZERO && bodies.velocity.spin[a] == Vec3::ZERO {
            flags |= ZERO_A;
        }
        if dyn_b {
            flags |= DYN_B;
            response[1] = Jacobian {
                linear: row.jacobian[1].linear * bodies.inv_mass[b],
                angular: bodies.inv_inertia[b] * row.jacobian[1].angular,
            };
            denominator += row.jacobian[1].linear.dot(response[1].linear) + row.jacobian[1].angular.dot(response[1].angular);
        } else if a == b {
            flags |= ZERO_B;
        } else if !(row.jacobian[1].linear.is_finite() && row.jacobian[1].angular.is_finite()) {
            denominator += f32::NAN;
        } else if bodies.velocity.linear[b] == Vec3::ZERO && bodies.velocity.spin[b] == Vec3::ZERO {
            flags |= ZERO_B;
        }
        let mass = if denominator > 0.0 { denominator.recip() } else { 0.0 };
        let (mass, softness) = softened_mass(mass, row.compliance);
        let mobile = row.bodies.map(|id| bodies.inv_mass[id] > 0.0);
        let [first, second] = row.bodies.map(|id| bodies.meta[id].root);
        let root = match mobile { [true, true] => first.min(second), [false, true] => second, _ => first };
        let scales = row.bodies.map(|id| bodies.meta[id].joint_pose_scale);
        Self { row, response, mass, flags, softness, mobile, root, dt, position_impulse: 0.0, position_response: PositionResponse::Physical(scales) }
    }

    #[inline]
    pub(super) fn bilateral(&self) -> bool {
        self.mass > 0.0 && self.row.min_impulse == f32::NEG_INFINITY && self.row.max_impulse == f32::INFINITY
    }

    #[inline]
    pub(super) fn speed(&self, velocity: &Velocities) -> f32 {
        let [a, b] = self.row.bodies;
        let [ja, jb] = &self.row.jacobian;
        match self.flags & (ZERO_A | ZERO_B) {
            ZERO_B => ja.linear.dot(velocity.linear[a]) + ja.angular.dot(velocity.spin[a]),
            ZERO_A => jb.linear.dot(velocity.linear[b]) + jb.angular.dot(velocity.spin[b]),
            _ => ja.linear.dot(velocity.linear[a]) + ja.angular.dot(velocity.spin[a])
                + jb.linear.dot(velocity.linear[b]) + jb.angular.dot(velocity.spin[b]),
        }
    }

    #[inline]
    pub(super) fn apply(&self, delta: f32, velocity: &mut Velocities) {
        self.apply_response(delta, velocity, self.response);
    }

    #[inline]
    fn apply_response(&self, delta: f32, velocity: &mut Velocities, response: [Jacobian; 2]) {
        if delta == 0.0 || self.mass == 0.0 { return; }
        let [a, b] = self.row.bodies;
        let [ra, rb] = &response;
        if self.flags & DYN_A != 0 {
            velocity.linear[a] += ra.linear * delta;
            velocity.spin[a] += ra.angular * delta;
        }
        if self.flags & DYN_B != 0 {
            velocity.linear[b] += rb.linear * delta;
            velocity.spin[b] += rb.angular * delta;
        }
    }

    pub(super) fn needs_joint_pose_mass(&self) -> bool {
        if !self.row.joint_pose_mass || self.row.position_target.is_none() { return false; }
        if self.row.midpoint_axis != 0 { return true; }
        let (PositionResponse::Physical(scales) | PositionResponse::Joint { scales, .. }) = self.position_response;
        (self.mobile == [true; 2] && scales[0] != scales[1]) || self.response.iter().any(|r| r.angular != Vec3::ZERO)
    }

    fn joint_response(&self, end: usize, scale: f32) -> Jacobian {
        // Studio 0.747 rod-offset-pose-fit: four densities and five endpoint offsets.
        // The pose inertia response has 0.05 times the translational mass scaling.
        Jacobian { linear: self.response[end].linear * scale, angular: self.response[end].angular * (0.05 * scale) }
    }

    pub(super) fn use_joint_pose_mass(&mut self) {
        let PositionResponse::Physical(scales) = self.position_response else { return };
        if self.row.position_target.is_none() { return; }
        let mut denominator = 0.0;
        for (end, (&scale, axis)) in scales.iter().zip(&self.row.jacobian).enumerate() {
            let response = self.joint_response(end, scale);
            denominator += axis.linear.dot(response.linear) + axis.angular.dot(response.angular);
        }
        let (mass, softness) = softened_mass(if denominator > 0.0 { denominator.recip() } else { 0.0 }, self.row.compliance);
        self.position_response = PositionResponse::Joint { scales, mass, softness };
    }

    pub(super) fn pose_response(&self, end: usize) -> Jacobian {
        match self.position_response {
            PositionResponse::Joint { scales, .. } => self.joint_response(end, scales[end]),
            _ => self.response[end],
        }
    }

    fn pose_mass(&self) -> (f32, f32) {
        match self.position_response {
            PositionResponse::Physical(_) => (self.mass, self.softness),
            PositionResponse::Joint { mass, softness, .. } => (mass, softness),
        }
    }

    pub(super) fn pose_softness(&self) -> f32 { self.pose_mass().1 }

    pub(super) fn apply_pose(&self, delta: f32, correction: &mut Velocities) {
        match self.position_response {
            PositionResponse::Physical(_) => self.apply(delta, correction),
            _ => self.apply_response(delta, correction, [self.pose_response(0), self.pose_response(1)]),
        }
    }

    #[inline]
    fn set(&mut self, impulse: f32, velocity: &mut Velocities) -> (bool, bool) {
        let old = self.row.impulse;
        let delta = impulse - old;
        if !delta.is_finite() { return (false, false); }
        self.row.impulse = impulse;
        self.apply(delta, velocity);
        (impulse.to_bits() != old.to_bits(), delta != 0.0)
    }

    #[inline]
    fn residual(&self, velocity: &Velocities) -> f32 {
        compliant_delta(self.row.target - self.speed(velocity), self.row.impulse, self.softness)
    }

    #[inline]
    fn trial(&self, velocity: &Velocities) -> f32 {
        self.row.impulse + self.residual(velocity) * self.mass
    }

    #[inline]
    pub fn solve(&mut self, velocity: &mut Velocities) -> (bool, bool) {
        self.set(self.trial(velocity).clamp(self.row.min_impulse, self.row.max_impulse), velocity)
    }

    fn solve_position(&mut self, correction: &mut Velocities) -> bool {
        let Some(target) = self.row.position_target.filter(|_| self.mass > 0.0) else { return false };
        let (mass, softness) = self.pose_mass();
        let residual = target - self.speed(correction) - softness * self.position_impulse;
        let next = (self.position_impulse + residual * mass).clamp(self.row.min_impulse, self.row.max_impulse);
        let delta = next - self.position_impulse;
        if !delta.is_finite() { return false; }
        self.position_impulse = next;
        self.apply_pose(delta, correction);
        delta != 0.0
    }
}

/// Studio 0.747 rigid-align-size: each axis uses the same fraction of the
/// three-dimensional trace, including the transverse axes of an elongated body.
fn condition_midpoint_block(external: &mut [(usize, ExternalEquation)]) {
    let Some(block) = external.last_chunk_mut::<3>() else { return };
    let (first, head) = &block[0];
    if !block.iter().enumerate().all(|(i, (ordinal, eq))| *ordinal == *first + i
        && eq.row.midpoint_axis == i as u8 + 1 && eq.row.bodies == head.row.bodies
        && eq.row.mechanism == head.row.mechanism && eq.bilateral() && eq.row.position_target.is_some()) { return; }
    let mut kinetic = [0.0; 3];
    let mut pose = [0.0; 3];
    for (i, (_, eq)) in block.iter().enumerate() {
        let PositionResponse::Physical(scales) = eq.position_response else { return };
        for (end, scale) in scales.into_iter().enumerate() {
            let j = eq.row.jacobian[end];
            let r = eq.response[end];
            let linear = j.linear.dot(r.linear);
            let angular = j.angular.dot(r.angular);
            kinetic[i] += linear + angular;
            pose[i] += scale * (linear + 0.05 * angular);
        }
    }
    let kinetic_softness = kinetic.iter().sum::<f32>() * (1e-5 / 3.0);
    let pose_softness = pose.iter().sum::<f32>() * (0.001 / 3.0);
    if !(kinetic_softness > 0.0 && pose_softness > 0.0 && kinetic_softness.is_finite() && pose_softness.is_finite()) { return; }
    for (i, (_, eq)) in block.iter_mut().enumerate() {
        let PositionResponse::Physical(scales) = eq.position_response else { unreachable!() };
        eq.mass = (kinetic[i] + kinetic_softness).recip();
        eq.softness = kinetic_softness;
        eq.row.use_joint_pose_mass();
        eq.position_response = PositionResponse::Joint { scales, mass: (pose[i] + pose_softness).recip(), softness: pose_softness };
    }
}

// A resting face with axial relative motion and a centered resultant has a uniform pressure solution.
// Solve its one normal degree of freedom without introducing a corner-order torque. Keep all four
// feature impulses so a translating, tilting or externally driven face resumes its ordinary rows.
// Three standing-stack takes leave the upper cubes in free fall for the first three frames.
// A fresh, unloaded face acquires a normal impulse only after relative motion compresses it.
fn unloaded_face(bodies: &Bodies, [a, b]: [usize; 2], manifold: &Manifold) -> bool {
    if manifold.len != 4 || bodies.meta[a].constrained || bodies.meta[b].constrained { return false; }
    let incoming = |id: usize, other: usize| {
        if bodies.inv_mass[other] == 0.0 && bodies.inv_mass[id] > 0.0 && bodies.meta[id].first {
            (bodies.meta[id].last_linear, bodies.meta[id].last_spin)
        } else { (bodies.velocity.linear[id], bodies.velocity.spin[id]) }
    };
    let (va, wa) = incoming(a, b);
    let (vb, wb) = incoming(b, a);
    if va != vb || wa != Vec3::ZERO || wb != Vec3::ZERO { return false; }
    let extent = bodies.pos[a].abs().max(bodies.pos[b].abs()).dot(manifold.normal.abs()).max(1.0);
    manifold.points.iter().all(|p| p.depth <= 2.0 * f32::EPSILON * extent)
}

fn centered_face(bodies: &Bodies, ends: [usize; 2], manifold: &Manifold) -> Option<Vec3> {
    let [a, b] = ends;
    if manifold.len != 4 || ends.iter().any(|&id| bodies.velocity.spin[id] != Vec3::ZERO || bodies.meta[id].constrained)
        || (bodies.velocity.linear[b] - bodies.velocity.linear[a]).cross(manifold.normal) != Vec3::ZERO { return None; }
    let first = manifold.points[0];
    if manifold.points[1..].iter().any(|p| p.depth != first.depth) { return None; }
    let center = first.pos + manifold.points[1..].iter().map(|p| p.pos - first.pos).sum::<Vec3>() * 0.25;
    ends.iter().all(|&id| bodies.inv_mass[id] == 0.0 || (center - bodies.pos[id]).cross(manifold.normal) == Vec3::ZERO).then_some(center)
}

/// Pair-invariant data hoisted once per colliding shape pair across up to 4 manifold contact points.
struct PairBuild {
    i: usize,
    j: usize,
    inv_ma: f32,
    inv_mb: f32,
    inv_ia: Mat3,
    inv_ib: Mat3,
    normal: Vec3,
    t1: Vec3,
    t2: Vec3,
    n_lin_a: f32,
    n_lin_b: f32,
    t0_lin_a: f32,
    t0_lin_b: f32,
    t1_lin_a: f32,
    t1_lin_b: f32,
    friction: f32,
    elasticity: f32,
    normal_acceleration: f32,
    recovery: f32,
    dt: f32,
    pair: usize,
    flags: u8,
}

impl PairBuild {
    #[allow(clippy::too_many_arguments)]
    #[inline]
    fn new(
        bodies: &Bodies,
        i: usize,
        j: usize,
        normal: Vec3,
        t1: Vec3,
        t2: Vec3,
        friction: f32,
        elasticity: f32,
        normal_acceleration: f32,
        dt: f32,
        pair: usize,
    ) -> Self {
        let inv_ma = bodies.inv_mass[i];
        let inv_mb = bodies.inv_mass[j];
        let dyn_a = inv_ma != 0.0;
        let dyn_b = inv_mb != 0.0;
        let mut flags = 0u8;
        if dyn_a {
            flags |= DYN_A;
        } else if bodies.velocity.linear[i] == Vec3::ZERO && bodies.velocity.spin[i] == Vec3::ZERO {
            flags |= ZERO_A;
        }
        if dyn_b {
            flags |= DYN_B;
        } else if bodies.velocity.linear[j] == Vec3::ZERO && bodies.velocity.spin[j] == Vec3::ZERO {
            flags |= ZERO_B;
        }
        let lin_a = |axis: Vec3| if dyn_a { let neg = -axis; neg.dot(neg * inv_ma) } else { 0.0 };
        let lin_b = |axis: Vec3| if dyn_b { axis.dot(axis * inv_mb) } else { 0.0 };
        Self {
            i,
            j,
            inv_ma,
            inv_mb,
            inv_ia: bodies.inv_inertia[i],
            inv_ib: bodies.inv_inertia[j],
            normal,
            t1,
            t2,
            n_lin_a: lin_a(normal),
            n_lin_b: lin_b(normal),
            t0_lin_a: lin_a(t1),
            t0_lin_b: lin_b(t1),
            t1_lin_a: lin_a(t2),
            t1_lin_b: lin_b(t2),
            friction,
            elasticity,
            normal_acceleration,
            recovery: RECOVERY,
            dt,
            pair,
            flags,
        }
    }
}

/// Compact 16-byte dirty-body gate checked before loading a 244-byte ContactRow on sweeps 1..SWEEPS.
#[derive(Clone, Copy)]
struct RowGate {
    a: u32,
    b: u32,
    va: u32,
    vb: u32,
}

/// Compact 20-byte dirty-body gate for split position sweeps 1..POSITION_SWEEPS.
#[derive(Clone, Copy)]
struct PosGate {
    row: u32,
    a: u32,
    b: u32,
    va: u32,
    vb: u32,
}

/// Compact contact constraint packing normal + 2 Coulomb tangents (~244 B vs 440 B),
/// sharing body ids, inverse masses, linear axes, and static-endpoint flags while keeping
/// bit-identical float32 evaluation order.
#[derive(Clone, Copy, Default)]
struct ContactRow {
    bodies: [u32; 2],
    inv_mass: [f32; 2],
    normal: Vec3,
    t1: Vec3,
    t2: Vec3,
    n_ang_j: [Vec3; 2],
    n_ang_r: [Vec3; 2],
    t0_ang_j: [Vec3; 2],
    t0_ang_r: [Vec3; 2],
    t1_ang_j: [Vec3; 2],
    t1_ang_r: [Vec3; 2],
    n_target: f32,
    n_mass: f32,
    n_softness: f32,
    t_softness: f32,
    n_impulse: f32,
    t_mass: [f32; 2],
    t_impulse: [f32; 2],
    friction: f32,
    bias: f32,
    correction_mass: f32,
    correction: f32,
    pair: u32,
    point: u8,
    flags: u8,
}

impl ContactRow {
    #[inline]
    fn build(
        pair: &PairBuild,
        bodies: &Bodies,
        offsets: [Vec3; 2],
        depth: f32,
        warm: Impulse,
        point: usize,
        impact_speed: Option<f32>,
    ) -> Self {
        let dyn_a = pair.flags & DYN_A != 0;
        let dyn_b = pair.flags & DYN_B != 0;
        let inv_ia = pair.inv_ia;
        let inv_ib = pair.inv_ib;

        let axis_terms = |axis: Vec3, lin_a: f32, lin_b: f32| -> ([Vec3; 2], [Vec3; 2], f32) {
            let neg = -axis;
            let ja_ang = offsets[0].cross(neg);
            let jb_ang = offsets[1].cross(axis);
            let mut denom = 0.0;
            let ra_ang = if dyn_a {
                let ra = inv_ia * ja_ang;
                denom += lin_a + ja_ang.dot(ra);
                ra
            } else {
                Vec3::ZERO
            };
            let rb_ang = if dyn_b {
                let rb = inv_ib * jb_ang;
                denom += lin_b + jb_ang.dot(rb);
                rb
            } else {
                Vec3::ZERO
            };
            let mass = if denom > 0.0 { denom.recip() } else { 0.0 };
            ([ja_ang, jb_ang], [ra_ang, rb_ang], mass)
        };

        let (n_ang_j, n_ang_r, mut n_mass) = axis_terms(pair.normal, pair.n_lin_a, pair.n_lin_b);
        let (t0_ang_j, t0_ang_r, mut t0_mass) = axis_terms(pair.t1, pair.t0_lin_a, pair.t0_lin_b);
        let (t1_ang_j, t1_ang_r, mut t1_mass) = axis_terms(pair.t2, pair.t1_lin_a, pair.t1_lin_b);
        let mut flags = pair.flags;
        if !(pair.normal.is_finite()
            && pair.t1.is_finite()
            && pair.t2.is_finite()
            && offsets[0].is_finite()
            && offsets[1].is_finite())
        {
            flags &= !(ZERO_A | ZERO_B);
            if !dyn_a || !dyn_b {
                n_mass = 0.0;
                t0_mass = 0.0;
                t1_mass = 0.0;
            }
        }

        // Sliding impacts use the incoming midpoint slip and the measured compliant response.
        // The separate position solve keeps the original unsoftened normal mass.
        let correction_mass = n_mass;
        let (n_mass, n_softness, t_mass, t_softness) = if impact_speed.is_some() {
            let (n, ns) = softened_mass(n_mass, CONTACT_COMPLIANCE);
            let (t, ts) = softened_mass(t0_mass, CONTACT_COMPLIANCE);
            (n, ns, [t, 0.0], ts)
        } else {
            let cross = t0_ang_j[0].dot(t1_ang_r[0]) + t0_ang_j[1].dot(t1_ang_r[1]);
            let tangent = (t0_mass.recip().max(t1_mass.recip()) + cross.abs()).recip();
            (n_mass, 0.0, [tangent; 2], 0.0)
        };
        let mut row = Self {
            bodies: [pair.i as u32, pair.j as u32],
            inv_mass: [pair.inv_ma, pair.inv_mb],
            normal: pair.normal,
            t1: pair.t1,
            t2: pair.t2,
            n_ang_j,
            n_ang_r,
            t0_ang_j,
            t0_ang_r,
            t1_ang_j,
            t1_ang_r,
            n_target: 0.0,
            n_mass,
            n_softness,
            t_softness,
            correction_mass,
            n_impulse: warm.normal,
            t_mass,
            t_impulse: [warm.tangent.dot(pair.t1), warm.tangent.dot(pair.t2)],
            friction: pair.friction,
            bias: (depth - SLOP).max(0.0) * pair.recovery / pair.dt,
            correction: 0.0,
            pair: pair.pair as u32,
            point: point as u8,
            flags,
        };
        let closing = row.speed_axis(pair.normal, n_ang_j, &bodies.velocity);
        row.n_target = if let Some(speed) = impact_speed {
            -pair.elasticity * speed
        } else if depth >= 0.0 {
            contact_speed(closing, pair.normal_acceleration, pair.elasticity)
        } else {
            depth / pair.dt
        };
        row
    }

    #[inline(always)]
    fn speed_axis(&self, axis: Vec3, ang_j: [Vec3; 2], velocity: &Velocities) -> f32 {
        let a = self.bodies[0] as usize;
        let b = self.bodies[1] as usize;
        match self.flags & (ZERO_A | ZERO_B) {
            ZERO_B => (-axis).dot(velocity.linear[a]) + ang_j[0].dot(velocity.spin[a]),
            ZERO_A => axis.dot(velocity.linear[b]) + ang_j[1].dot(velocity.spin[b]),
            _ => (-axis).dot(velocity.linear[a]) + ang_j[0].dot(velocity.spin[a])
                + axis.dot(velocity.linear[b]) + ang_j[1].dot(velocity.spin[b]),
        }
    }

    // Change in this point's normal speed per unit impulse at another point in the same pair.
    fn normal_response(&self, axis: Vec3, angular: [Vec3; 2]) -> f32 {
        self.normal.dot(axis) * (self.inv_mass[0] + self.inv_mass[1])
            + self.n_ang_j[0].dot(angular[0]) + self.n_ang_j[1].dot(angular[1])
    }

    /// A single corner can carry a sliding impact if its impulse leaves the rest of the
    /// face separating. Seed that coupled normal/friction solution before the ordinary sweeps.
    fn seed_sliding_corner(rows: &mut [Self], velocity: &Velocities) {
        for (i, row) in rows.iter().enumerate() {
            if row.t_softness == 0.0 { continue; }
            let n = row.n_target - row.speed_axis(row.normal, row.n_ang_j, velocity);
            let t = -row.speed_axis(row.t1, row.t0_ang_j, velocity);
            let cross = row.normal_response(row.t1, row.t0_ang_r);
            let determinant = 1.0 - cross * cross * row.n_mass * row.t_mass[0];
            if determinant <= 0.0 { continue; }
            let normal = (n - cross * row.t_mass[0] * t) * row.n_mass / determinant;
            let tangent = (t - cross * normal) * row.t_mass[0];
            if !(normal.is_finite() && normal > 0.0 && tangent.abs() <= row.friction * normal) { continue; }
            let separates = rows.iter().enumerate().all(|(j, other)| i == j || {
                let speed = other.speed_axis(other.normal, other.n_ang_j, velocity);
                speed + other.normal_response(row.normal, row.n_ang_r) * normal
                    + other.normal_response(row.t1, row.t0_ang_r) * tangent >= other.n_target
            });
            if separates {
                rows[i].n_impulse = normal;
                rows[i].t_impulse = [tangent, 0.0];
                break;
            }
        }
    }

    #[inline(always)]
    fn apply_axis(&self, axis: Vec3, ang_r: [Vec3; 2], delta: f32, velocity: &mut Velocities) {
        if delta == 0.0 { return; }
        let a = self.bodies[0] as usize;
        let b = self.bodies[1] as usize;
        if self.flags & DYN_A != 0 {
            velocity.linear[a] += ((-axis) * self.inv_mass[0]) * delta;
            velocity.spin[a] += ang_r[0] * delta;
        }
        if self.flags & DYN_B != 0 {
            velocity.linear[b] += (axis * self.inv_mass[1]) * delta;
            velocity.spin[b] += ang_r[1] * delta;
        }
    }

    #[inline(always)]
    fn apply_warm(&self, velocity: &mut Velocities) {
        let dn = self.n_impulse;
        let dt0 = self.t_impulse[0];
        let dt1 = self.t_impulse[1];
        if dn == 0.0 && dt0 == 0.0 && dt1 == 0.0 { return; }
        let a = self.bodies[0] as usize;
        let b = self.bodies[1] as usize;
        if self.flags & DYN_A != 0 {
            let inv = self.inv_mass[0];
            let mut lin = velocity.linear[a];
            let mut spin = velocity.spin[a];
            if dn != 0.0 { lin += ((-self.normal) * inv) * dn; spin += self.n_ang_r[0] * dn; }
            if dt0 != 0.0 { lin += ((-self.t1) * inv) * dt0; spin += self.t0_ang_r[0] * dt0; }
            if dt1 != 0.0 { lin += ((-self.t2) * inv) * dt1; spin += self.t1_ang_r[0] * dt1; }
            velocity.linear[a] = lin;
            velocity.spin[a] = spin;
        }
        if self.flags & DYN_B != 0 {
            let inv = self.inv_mass[1];
            let mut lin = velocity.linear[b];
            let mut spin = velocity.spin[b];
            if dn != 0.0 { lin += (self.normal * inv) * dn; spin += self.n_ang_r[1] * dn; }
            if dt0 != 0.0 { lin += (self.t1 * inv) * dt0; spin += self.t0_ang_r[1] * dt0; }
            if dt1 != 0.0 { lin += (self.t2 * inv) * dt1; spin += self.t1_ang_r[1] * dt1; }
            velocity.linear[b] = lin;
            velocity.spin[b] = spin;
        }
    }

    /// Fuses normal and both tangent solves while keeping endpoint velocities in registers
    /// (1 load + at most 1 store per endpoint instead of 6), specializing static-partner and
    /// dynamic-pair modes to remove inner branches while preserving exact float32 order.
    /// Returns `(impulse_bits_changed, velocity_modified)`.
    #[inline(always)]
    fn solve(&mut self, velocity: &mut Velocities) -> (bool, bool) {
        match self.flags {
            MODE_A_ONLY => self.solve_a_only(velocity),
            MODE_B_ONLY => self.solve_b_only(velocity),
            MODE_BOTH_DYN => self.solve_both_dyn(velocity),
            _ => self.solve_general(velocity),
        }
    }

    #[inline(always)]
    fn solve_a_only(&mut self, velocity: &mut Velocities) -> (bool, bool) {
        let a = self.bodies[0] as usize;
        let mut la = velocity.linear[a];
        let mut sa = velocity.spin[a];
        let inv_a = self.inv_mass[0];
        let mut dirty = false;

        let old_n = self.n_impulse;
        let speed_n = (-self.normal).dot(la) + self.n_ang_j[0].dot(sa);
        let next_n = (old_n + compliant_delta(self.n_target - speed_n, old_n, self.n_softness) * self.n_mass).max(0.0);
        let dn = next_n - old_n;
        self.n_impulse = next_n;
        if dn != 0.0 {
            dirty = true;
            la += ((-self.normal) * inv_a) * dn;
            sa += self.n_ang_r[0] * dn;
        }
        let mut changed = next_n.to_bits() != old_n.to_bits();

        let s0 = (-self.t1).dot(la) + self.t0_ang_j[0].dot(sa);
        let x = self.t_impulse[0] + compliant_delta(0.0 - s0, self.t_impulse[0], self.t_softness) * self.t_mass[0];
        let s1 = (-self.t2).dot(la) + self.t1_ang_j[0].dot(sa);
        let y = self.t_impulse[1] + (0.0 - s1) * self.t_mass[1];
        let limit = self.friction * next_n;
        let len2 = x * x + y * y;
        let scale = if len2 > limit * limit { limit / len2.sqrt() } else { 1.0 };
        let next0 = x * scale;
        let next1 = y * scale;
        let old0 = self.t_impulse[0];
        let old1 = self.t_impulse[1];
        self.t_impulse = [next0, next1];
        let d0 = next0 - old0;
        if d0 != 0.0 {
            dirty = true;
            la += ((-self.t1) * inv_a) * d0;
            sa += self.t0_ang_r[0] * d0;
        }
        let d1 = next1 - old1;
        if d1 != 0.0 {
            dirty = true;
            la += ((-self.t2) * inv_a) * d1;
            sa += self.t1_ang_r[0] * d1;
        }
        changed |= next0.to_bits() != old0.to_bits() || next1.to_bits() != old1.to_bits();

        if dirty {
            velocity.linear[a] = la;
            velocity.spin[a] = sa;
        }
        (changed, dirty)
    }

    #[inline(always)]
    fn solve_b_only(&mut self, velocity: &mut Velocities) -> (bool, bool) {
        let b = self.bodies[1] as usize;
        let mut lb = velocity.linear[b];
        let mut sb = velocity.spin[b];
        let inv_b = self.inv_mass[1];
        let mut dirty = false;

        let old_n = self.n_impulse;
        let speed_n = self.normal.dot(lb) + self.n_ang_j[1].dot(sb);
        let next_n = (old_n + compliant_delta(self.n_target - speed_n, old_n, self.n_softness) * self.n_mass).max(0.0);
        let dn = next_n - old_n;
        self.n_impulse = next_n;
        if dn != 0.0 {
            dirty = true;
            lb += (self.normal * inv_b) * dn;
            sb += self.n_ang_r[1] * dn;
        }
        let mut changed = next_n.to_bits() != old_n.to_bits();

        let s0 = self.t1.dot(lb) + self.t0_ang_j[1].dot(sb);
        let x = self.t_impulse[0] + compliant_delta(0.0 - s0, self.t_impulse[0], self.t_softness) * self.t_mass[0];
        let s1 = self.t2.dot(lb) + self.t1_ang_j[1].dot(sb);
        let y = self.t_impulse[1] + (0.0 - s1) * self.t_mass[1];
        let limit = self.friction * next_n;
        let len2 = x * x + y * y;
        let scale = if len2 > limit * limit { limit / len2.sqrt() } else { 1.0 };
        let next0 = x * scale;
        let next1 = y * scale;
        let old0 = self.t_impulse[0];
        let old1 = self.t_impulse[1];
        self.t_impulse = [next0, next1];
        let d0 = next0 - old0;
        if d0 != 0.0 {
            dirty = true;
            lb += (self.t1 * inv_b) * d0;
            sb += self.t0_ang_r[1] * d0;
        }
        let d1 = next1 - old1;
        if d1 != 0.0 {
            dirty = true;
            lb += (self.t2 * inv_b) * d1;
            sb += self.t1_ang_r[1] * d1;
        }
        changed |= next0.to_bits() != old0.to_bits() || next1.to_bits() != old1.to_bits();

        if dirty {
            velocity.linear[b] = lb;
            velocity.spin[b] = sb;
        }
        (changed, dirty)
    }

    #[inline(always)]
    fn solve_both_dyn(&mut self, velocity: &mut Velocities) -> (bool, bool) {
        let a = self.bodies[0] as usize;
        let b = self.bodies[1] as usize;
        let mut la = velocity.linear[a];
        let mut sa = velocity.spin[a];
        let mut lb = velocity.linear[b];
        let mut sb = velocity.spin[b];
        let inv_a = self.inv_mass[0];
        let inv_b = self.inv_mass[1];
        let mut dirty = false;

        let old_n = self.n_impulse;
        let speed_n = (-self.normal).dot(la) + self.n_ang_j[0].dot(sa) + self.normal.dot(lb) + self.n_ang_j[1].dot(sb);
        let next_n = (old_n + compliant_delta(self.n_target - speed_n, old_n, self.n_softness) * self.n_mass).max(0.0);
        let dn = next_n - old_n;
        self.n_impulse = next_n;
        if dn != 0.0 {
            dirty = true;
            la += ((-self.normal) * inv_a) * dn;
            sa += self.n_ang_r[0] * dn;
            lb += (self.normal * inv_b) * dn;
            sb += self.n_ang_r[1] * dn;
        }
        let mut changed = next_n.to_bits() != old_n.to_bits();

        let s0 = (-self.t1).dot(la) + self.t0_ang_j[0].dot(sa) + self.t1.dot(lb) + self.t0_ang_j[1].dot(sb);
        let x = self.t_impulse[0] + compliant_delta(0.0 - s0, self.t_impulse[0], self.t_softness) * self.t_mass[0];
        let s1 = (-self.t2).dot(la) + self.t1_ang_j[0].dot(sa) + self.t2.dot(lb) + self.t1_ang_j[1].dot(sb);
        let y = self.t_impulse[1] + (0.0 - s1) * self.t_mass[1];
        let limit = self.friction * next_n;
        let len2 = x * x + y * y;
        let scale = if len2 > limit * limit { limit / len2.sqrt() } else { 1.0 };
        let next0 = x * scale;
        let next1 = y * scale;
        let old0 = self.t_impulse[0];
        let old1 = self.t_impulse[1];
        self.t_impulse = [next0, next1];
        let d0 = next0 - old0;
        if d0 != 0.0 {
            dirty = true;
            la += ((-self.t1) * inv_a) * d0;
            sa += self.t0_ang_r[0] * d0;
            lb += (self.t1 * inv_b) * d0;
            sb += self.t0_ang_r[1] * d0;
        }
        let d1 = next1 - old1;
        if d1 != 0.0 {
            dirty = true;
            la += ((-self.t2) * inv_a) * d1;
            sa += self.t1_ang_r[0] * d1;
            lb += (self.t2 * inv_b) * d1;
            sb += self.t1_ang_r[1] * d1;
        }
        changed |= next0.to_bits() != old0.to_bits() || next1.to_bits() != old1.to_bits();

        if dirty {
            velocity.linear[a] = la;
            velocity.spin[a] = sa;
            velocity.linear[b] = lb;
            velocity.spin[b] = sb;
        }
        (changed, dirty)
    }

    #[inline(never)]
    fn solve_general(&mut self, velocity: &mut Velocities) -> (bool, bool) {
        let a = self.bodies[0] as usize;
        let b = self.bodies[1] as usize;
        let flags = self.flags;
        let read_a = flags & ZERO_A == 0;
        let read_b = flags & ZERO_B == 0;
        let dyn_a = flags & DYN_A != 0;
        let dyn_b = flags & DYN_B != 0;
        let (mut la, mut sa) = if read_a { (velocity.linear[a], velocity.spin[a]) } else { (Vec3::ZERO, Vec3::ZERO) };
        let (mut lb, mut sb) = if read_b { (velocity.linear[b], velocity.spin[b]) } else { (Vec3::ZERO, Vec3::ZERO) };
        let mut dirty = false;

        let speed_of = |axis: Vec3, ang_j: [Vec3; 2], la: Vec3, sa: Vec3, lb: Vec3, sb: Vec3| -> f32 {
            match flags & (ZERO_A | ZERO_B) {
                ZERO_B => (-axis).dot(la) + ang_j[0].dot(sa),
                ZERO_A => axis.dot(lb) + ang_j[1].dot(sb),
                _ => (-axis).dot(la) + ang_j[0].dot(sa) + axis.dot(lb) + ang_j[1].dot(sb),
            }
        };

        let old_n = self.n_impulse;
        let speed_n = speed_of(self.normal, self.n_ang_j, la, sa, lb, sb);
        let next_n = (old_n + compliant_delta(self.n_target - speed_n, old_n, self.n_softness) * self.n_mass).max(0.0);
        let dn = next_n - old_n;
        self.n_impulse = next_n;
        if dn != 0.0 {
            dirty = true;
            if dyn_a { la += ((-self.normal) * self.inv_mass[0]) * dn; sa += self.n_ang_r[0] * dn; }
            if dyn_b { lb += (self.normal * self.inv_mass[1]) * dn; sb += self.n_ang_r[1] * dn; }
        }
        let mut changed = next_n.to_bits() != old_n.to_bits();

        let s0 = speed_of(self.t1, self.t0_ang_j, la, sa, lb, sb);
        let x = self.t_impulse[0] + compliant_delta(0.0 - s0, self.t_impulse[0], self.t_softness) * self.t_mass[0];
        let s1 = speed_of(self.t2, self.t1_ang_j, la, sa, lb, sb);
        let y = self.t_impulse[1] + (0.0 - s1) * self.t_mass[1];
        let limit = self.friction * next_n;
        let len2 = x * x + y * y;
        let scale = if len2 > limit * limit { limit / len2.sqrt() } else { 1.0 };
        let next0 = x * scale;
        let next1 = y * scale;
        let old0 = self.t_impulse[0];
        let old1 = self.t_impulse[1];
        self.t_impulse = [next0, next1];
        let d0 = next0 - old0;
        if d0 != 0.0 {
            dirty = true;
            if dyn_a { la += ((-self.t1) * self.inv_mass[0]) * d0; sa += self.t0_ang_r[0] * d0; }
            if dyn_b { lb += (self.t1 * self.inv_mass[1]) * d0; sb += self.t0_ang_r[1] * d0; }
        }
        let d1 = next1 - old1;
        if d1 != 0.0 {
            dirty = true;
            if dyn_a { la += ((-self.t2) * self.inv_mass[0]) * d1; sa += self.t1_ang_r[0] * d1; }
            if dyn_b { lb += (self.t2 * self.inv_mass[1]) * d1; sb += self.t1_ang_r[1] * d1; }
        }
        changed |= next0.to_bits() != old0.to_bits() || next1.to_bits() != old1.to_bits();

        if dirty {
            if dyn_a { velocity.linear[a] = la; velocity.spin[a] = sa; }
            if dyn_b { velocity.linear[b] = lb; velocity.spin[b] = sb; }
        }
        (changed, dirty && (dyn_a || dyn_b))
    }
}

/// Compact 1-dynamic-body external equation solved in CPU registers when all external rows are
/// uncoupled (zero contacts, at most one dynamic body per row, contiguous per body).
#[derive(Clone, Copy)]
struct SingleEq {
    row_index: usize,
    jl: Vec3,
    ja: Vec3,
    rl: Vec3,
    ra: Vec3,
    target: f32,
    min_impulse: f32,
    max_impulse: f32,
    mass: f32,
    impulse: f32,
    /// Precomputed static partner velocity dot products when the static partner moves (conveyor).
    static_lin: f32,
    static_ang: f32,
    /// 0 = no moving static partner, 1 = moving static partner is A, 2 = moving static partner is B.
    static_mode: u8,
}

#[derive(Default)]
struct Equations {
    rows: Vec<ContactRow>,
    pos_rows: Vec<u32>,
    external: Vec<(usize, ExternalEquation)>,
    impulse_blocks: Vec<ImpulseBlock>,
    direct: Direct,
    gates: Vec<RowGate>,
    pos_gates: Vec<PosGate>,
    body_ver: Vec<u32>,
    ver_counter: u32,
}

/// Consecutive orthogonal rows share one impulse radius. The scalar row and LDL layouts stay unchanged.
struct ImpulseBlock {
    first: usize,
    width: usize,
    inverse: Mat3,
}

fn prepare_impulse_blocks(external: &[(usize, ExternalEquation)], blocks: &mut Vec<ImpulseBlock>) {
    blocks.clear();
    for (first, (ordinal, head)) in external.iter().enumerate() {
        let width = head.row.magnitude_axes as usize;
        if width < 2 { continue; }
        let Some(group) = external.get(first..first + width) else { continue };
        // A nonfinite source row can be rejected before this batch is built.
        // Its neighbours must never couple to a different drive in its place.
        if !group.iter().enumerate().skip(1).all(|(i, (index, equation))| *index == ordinal + i && equation.row.magnitude_axes == 0) { continue; }
        let mut columns = [Vec3::X, Vec3::Y, Vec3::Z];
        let mut diagonal = Vec3::ZERO;
        let mut coupled = false;
        for (i, (_, equation)) in group.iter().enumerate() {
            diagonal[i] = equation.mass;
            // The scalar effective mass already includes this row's compliance.
            columns[i][i] = if equation.mass > 0.0 { equation.mass.recip() } else { 0.0 };
            for (j, (_, other)) in group.iter().enumerate().skip(i + 1) {
                let cross: f32 = other.row.jacobian.iter().zip(&equation.response)
                    .map(|(jacobian, response)| jacobian.linear.dot(response.linear) + jacobian.angular.dot(response.angular)).sum();
                columns[i][j] = cross;
                columns[j][i] = cross;
                coupled |= cross != 0.0;
            }
        }
        let mut inverse = Mat3::from_diagonal(diagonal);
        if coupled {
            let matrix = Mat3::from_cols(columns[0], columns[1], columns[2]);
            if matrix.determinant() > 0.0 {
                let full = matrix.inverse();
                if full.is_finite() { inverse = full; }
            }
        }
        blocks.push(ImpulseBlock { first, width, inverse });
    }
}

#[derive(Default)]
struct NarrowChunk {
    rows: Vec<ContactRow>,
    pos_rows: Vec<u32>,
    hits: Vec<(usize, usize)>,
}

type NarrowWork<'a> = (usize, &'a mut [(Pair, Cache)], &'a mut NarrowChunk);

#[derive(Default)]
struct NarrowScratch {
    weights: Vec<u16>,
    chunks: Vec<NarrowChunk>,
    cached_step: u64,
    max_pair_weight: u16,
    #[cfg(test)]
    last_chunks: usize,
}

#[derive(Default)]
pub(super) struct Solver {
    equations: Equations,
    narrow: NarrowScratch,
    parallel: Parallel,
    body_stamp: Vec<u32>,
    stamp: u32,
    single_eqs: Vec<SingleEq>,
    symbols: SymbolPool,
    stiffness: super::stiffness::PointStiffness,
}

#[inline]
fn pair_work(a: &Shape, b: &Shape) -> u16 {
    match (a, b) {
        (Shape::Ball { .. }, Shape::Ball { .. }) => 4,
        (Shape::Ball { .. }, Shape::Box { .. }) | (Shape::Box { .. }, Shape::Ball { .. }) => 6,
        (Shape::Ball { .. }, Shape::Cylinder { .. }) | (Shape::Cylinder { .. }, Shape::Ball { .. }) => 12,
        (Shape::Box { half: a }, Shape::Box { half: b }) => {
            // Mirrors `collide::boxes::oriented`: high-aspect pairs bail out to f64 SAT (~10-15x cost).
            if a.max_element().max(b.max_element()) > 128.0 * a.min_element().min(b.min_element()) {
                300
            } else {
                28
            }
        }
        (Shape::Ball { .. }, _) | (_, Shape::Ball { .. }) => 44,
        (Shape::Cylinder { .. }, Shape::Cylinder { .. }) => 64,
        _ => 400,
    }
}

/// Sound upper bound on `pair_work(a, b)` over all active pairs in `bodies`, computed at most once
/// per step so small Ball/Box scenes skip scanning `contacts.current` on every substep.
fn scene_max_pair_weight(bodies: &Bodies) -> u16 {
    let mut has_ball = false;
    let mut has_box = false;
    let mut has_dyn_box = false;
    let mut has_cyl = false;
    let mut cyl_count = 0usize;
    let mut has_complex = false;
    let mut max_box_half = 0.0f32;
    let mut min_box_half = f32::INFINITY;
    for shape in &bodies.shapes {
        match &shape.shape {
            Shape::Ball { .. } => has_ball = true,
            Shape::Box { half } => {
                has_box = true;
                if bodies.inv_mass[shape.body] > 0.0 {
                    has_dyn_box = true;
                }
                max_box_half = max_box_half.max(half.max_element());
                min_box_half = min_box_half.min(half.min_element());
            }
            Shape::Cylinder { .. } => {
                has_cyl = true;
                cyl_count += 1;
            }
            _ => has_complex = true,
        }
    }
    if has_complex {
        return 400;
    }
    if has_cyl && (has_box || cyl_count >= 2) {
        return if has_box { 400 } else { 64 };
    }
    if has_dyn_box {
        return if max_box_half > 128.0 * min_box_half { 300 } else { 28 };
    }
    if has_cyl && has_ball {
        return 12;
    }
    if has_box && has_ball {
        return 6;
    }
    4
}

struct ContactOut<'a> {
    rows: &'a mut Vec<ContactRow>,
    pos_rows: &'a mut Vec<u32>,
}

#[inline(always)]
fn collide_pair(
    bodies: &Bodies,
    pair_index: usize,
    pair: Pair,
    cache: &mut Cache,
    tick: Substep,
    manifold: &mut Manifold,
    out: &mut ContactOut<'_>,
) -> Option<(usize, usize)> {
    let (a, b) = (&bodies.shapes[pair.0], &bodies.shapes[pair.1]);
    let (i, j) = (a.body, b.body);
    let (stride, dt) = tick.pair(bodies, [i, j])?;
    let gravity_step = tick.gravity * dt;
    if !collide(&a.shape, &a.pose, &b.shape, &b.pose, MARGIN, manifold)
        || !manifold.normal.is_finite() || manifold.len == 0
        || manifold.points[..manifold.len as usize].iter().any(|p| !p.pos.is_finite() || !p.depth.is_finite()) {
        cache.len = 0;
        return None;
    }
    if cache.len == 0 && matches!((&a.shape, &b.shape), (Shape::Box { .. }, Shape::Box { .. }))
        && unloaded_face(bodies, [i, j], manifold) { return None; }
    let (friction, elasticity) = a.material.combine(b.material);
    let normal = manifold.normal;
    let normal_acceleration = match (bodies.inv_mass[i] > 0.0, bodies.inv_mass[j] > 0.0) {
        (true, false) => -normal.dot(gravity_step),
        (false, true) => normal.dot(gravity_step),
        _ => 0.0,
    };
    let t1 = normal.any_orthonormal_vector();
    let t2 = normal.cross(t1);
    let recovery = match (stride, manifold.len, &a.shape, &b.shape) {
        // In two 0.747 overlap takes a fresh four-corner box face retained 0.306577 of
        // excess depth after one fine tick. The next five retained 0.00292919 together.
        (1, 4, Shape::Box { .. }, Shape::Box { .. }) if bodies.inv_mass[i] == 0.0 || bodies.inv_mass[j] == 0.0 => {
            if cache.len == 0 { 1.0 - 0.306577 } else { 1.0 - 0.3114 }
        }
        (1, ..) => RECOVERY,
        _ => COARSE_RECOVERY,
    };
    let fresh_box_face = cache.len == 0 && manifold.len > 1
        && matches!((&a.shape, &b.shape), (Shape::Box { .. }, Shape::Box { .. }));
    let first_row = out.rows.len();
    cache.refresh(manifold, &a.pose, &b.pose, SLOP);
    let points = &manifold.points[..cache.len];
    let center = if matches!((&a.shape, &b.shape), (Shape::Box { .. }, Shape::Box { .. })) { centered_face(bodies, [i, j], manifold) } else { None };
    let count = if center.is_some() { 1 } else { points.len() };
    let mut pair_build = PairBuild::new(
        bodies, i, j, normal, t1, t2, friction, elasticity, normal_acceleration, dt, pair_index,
    );
    pair_build.recovery = recovery;
    let queued = [i, j].map(|id| bodies.drive_samples.at_physical_start(id, bodies.meta[id].root, tick.index));
    let has_impulse = queued[0].is_some() || queued[1].is_some();
    for (point, p) in points[..count].iter().enumerate() {
        let at = center.unwrap_or(p.pos);
        let offsets = [at - bodies.pos[i], at - bodies.pos[j]];
        let mut incoming = bodies.incoming_at(j, offsets[1]) - bodies.incoming_at(i, offsets[0]);
        if has_impulse {
            let change_at = |side: usize| queued[side].map_or(Vec3::ZERO, |(v, w)| v + w.cross(offsets[side]));
            incoming -= change_at(1) - change_at(0);
        }
        let approach = incoming.dot(normal);
        let impact_axis = if p.depth >= 0.0 && approach <= -BOUNCE_SPEED {
            let slip = normal.cross(incoming.cross(normal));
            if slip.length_squared() > 1e-12 * incoming.length_squared() { slip.try_normalize() } else { None }
        } else { None };
        let mut warm = cache.points[point];
        if center.is_some() {
            for corner in &cache.points[1..cache.len] {
                warm.normal += corner.normal;
                warm.tangent += corner.tangent;
            }
        }
        let point = if center.is_some() { cache.points.len() } else { point };
        let sliding;
        let pair = if let Some(axis) = impact_axis {
            sliding = PairBuild { recovery, ..PairBuild::new(bodies, i, j, normal, axis, Vec3::ZERO,
                friction, elasticity, normal_acceleration, dt, pair_index) };
            &sliding
        } else { &pair_build };
        let mut row = ContactRow::build(pair, bodies, offsets, p.depth, warm, point, impact_axis.map(|_| approach));
        if has_impulse && impact_axis.is_none() && p.depth >= 0.0 {
            let closing = row.speed_axis(normal, row.n_ang_j, &bodies.velocity);
            row.n_target = restitution_target(closing, approach, elasticity);
        }
        if row.bias > 0.0 {
            out.pos_rows.push(out.rows.len() as u32);
        }
        out.rows.push(row);
    }
    if fresh_box_face && count > 1 {
        ContactRow::seed_sliding_corner(&mut out.rows[first_row..], &bodies.velocity);
    }
    Some((i, j))
}

impl Solver {
    pub fn step(&mut self, bodies: &mut Bodies, contacts: &mut Contacts, islands: &mut Islands, rows: &mut [Row], point_starts: &[usize], tick: Substep) {
        if point_starts.is_empty() && contacts.current.is_empty() && !rows.is_empty() && self.solve_uncoupled_external(bodies, rows, tick) {
            return;
        }
        self.stiffness.apply(bodies, rows, point_starts, tick);
        self.equations.rows.clear();
        self.equations.pos_rows.clear();
        self.equations.external.clear();
        for (index, row) in rows.iter_mut().enumerate() {
            let [a, b] = row.bodies;
            let finite = row.valid();
            if !finite || !bodies.live(a) || !bodies.live(b) || bodies.meta[a].world != bodies.meta[b].world || bodies.meta[a].held || bodies.meta[b].held
                || !bodies.meta[a].prepared && !bodies.meta[b].prepared
                || (bodies.inv_mass[a] == 0.0 && bodies.inv_mass[b] == 0.0) {
                row.impulse = 0.0;
                continue;
            }
            let Some((_, dt)) = tick.pair(bodies, [a, b]) else { continue };
            bodies.meta[a].constrained = true;
            bodies.meta[b].constrained = true;
            if bodies.inv_mass[a] > 0.0 && bodies.inv_mass[b] > 0.0 { islands.join(a, b); }
            let mut constraint = *row;
            if a == b {
                let [first, second] = constraint.jacobian;
                constraint.jacobian = [Jacobian { linear: first.linear + second.linear, angular: first.angular + second.angular }, Jacobian::default()];
            }
            self.equations.external.push((index, ExternalEquation::new(constraint, bodies, dt)));
            if row.midpoint_axis == 3 { condition_midpoint_block(&mut self.equations.external); }
        }
        if !self.narrowphase_parallel(bodies, contacts, islands, tick) {
            let mut manifold = Manifold::default();
            let mut out = ContactOut { rows: &mut self.equations.rows, pos_rows: &mut self.equations.pos_rows };
            for (pair_index, (pair, cache)) in contacts.current.iter_mut().enumerate() {
                if let Some((i, j)) = collide_pair(bodies, pair_index, *pair, cache, tick, &mut manifold, &mut out) {
                    if bodies.inv_mass[i] > 0.0 && bodies.inv_mass[j] > 0.0 { islands.join(i, j); }
                    bodies.meta[i].contact = true;
                    bodies.meta[j].contact = true;
                }
            }
        }
        if !self.parallel.solve(bodies, islands, &mut self.equations, contacts, rows, &mut self.symbols) {
            self.equations.acquire_symbols(&mut self.symbols);
            self.equations.solve(&mut bodies.velocity, &mut bodies.correction);
            self.equations.release_symbols(&mut self.symbols);
            self.equations.save(contacts, rows);
        }
        if !point_starts.is_empty() { self.stiffness.restore_inertia(bodies); }
    }

    #[inline(never)]
    fn narrowphase_parallel(&mut self, bodies: &mut Bodies, contacts: &mut Contacts, islands: &mut Islands, tick: Substep) -> bool {
        #[cfg(test)]
        { self.narrow.last_chunks = 0; }
        let pair_count = contacts.current.len();
        if pair_count < parallel::NARROW_MIN_PAIRS {
            return false;
        }
        let max_workers = parallel::active_workers();
        if max_workers < 2 {
            return false;
        }
        let sid = parallel::step_id();
        if sid == 0 || sid != self.narrow.cached_step {
            self.narrow.max_pair_weight = scene_max_pair_weight(bodies);
            self.narrow.cached_step = sid;
        }
        if pair_count.saturating_mul(self.narrow.max_pair_weight as usize) < parallel::NARROW_MIN_TOTAL_WORK {
            return false;
        }
        self.narrow.weights.clear();
        self.narrow.weights.reserve(pair_count);
        let mut total_work = 0usize;
        for (pair, _) in &contacts.current {
            let w = pair_work(&bodies.shapes[pair.0].shape, &bodies.shapes[pair.1].shape);
            self.narrow.weights.push(w);
            total_work += w as usize;
        }
        let plan = parallel::plan_narrowphase(total_work, pair_count, max_workers);
        if plan.workers < 2 {
            return false;
        }
        // Partition `0..pair_count` into work-balanced contiguous slices preserving exact pair order.
        let target_chunks = plan.chunks.min(parallel::MAX_CHUNKS).min(pair_count);
        let mut bounds = [(0usize, 0usize); parallel::MAX_CHUNKS];
        let mut actual_chunks = 0usize;
        let mut start = 0usize;
        let mut acc = 0usize;
        for (idx, &w) in self.narrow.weights.iter().enumerate() {
            acc += w as usize;
            let remaining_chunks = target_chunks - actual_chunks;
            if remaining_chunks > 1 {
                let target = (actual_chunks + 1) * total_work / target_chunks;
                let remaining_pairs = pair_count - (idx + 1);
                if acc >= target && remaining_pairs >= remaining_chunks - 1 {
                    bounds[actual_chunks] = (start, idx + 1);
                    actual_chunks += 1;
                    start = idx + 1;
                }
            }
        }
        if start < pair_count {
            bounds[actual_chunks] = (start, pair_count);
            actual_chunks += 1;
        }
        if actual_chunks < 2 {
            return false;
        }
        if self.narrow.chunks.len() < actual_chunks {
            self.narrow.chunks.resize_with(actual_chunks, NarrowChunk::default);
        }
        let bodies_ref: &Bodies = bodies;
        let mut work: [Option<NarrowWork<'_>>; parallel::MAX_CHUNKS] = [const { None }; parallel::MAX_CHUNKS];
        let mut rest_pairs = contacts.current.as_mut_slice();
        for (slot, (&(s, e), chunk)) in work[..actual_chunks].iter_mut().zip(bounds[..actual_chunks].iter().zip(self.narrow.chunks[..actual_chunks].iter_mut())) {
            let (head, tail) = rest_pairs.split_at_mut(e - s);
            rest_pairs = tail;
            *slot = Some((s, head, chunk));
        }
        parallel::par_for_each_mut(&mut work[..actual_chunks], plan.workers, |_, item| {
            let (base_index, slice, chunk) = item.as_mut().expect("initialized narrowphase chunk");
            let base = *base_index;
            chunk.rows.clear();
            chunk.pos_rows.clear();
            chunk.hits.clear();
            let mut manifold = Manifold::default();
            let mut out = ContactOut { rows: &mut chunk.rows, pos_rows: &mut chunk.pos_rows };
            for (offset, (pair, cache)) in slice.iter_mut().enumerate() {
                if let Some(hit) = collide_pair(bodies_ref, base + offset, *pair, cache, tick, &mut manifold, &mut out) {
                    chunk.hits.push(hit);
                }
            }
        });
        for chunk in &mut self.narrow.chunks[..actual_chunks] {
            for &(i, j) in &chunk.hits {
                if bodies.inv_mass[i] > 0.0 && bodies.inv_mass[j] > 0.0 { islands.join(i, j); }
                bodies.meta[i].contact = true;
                bodies.meta[j].contact = true;
            }
            let base_row = self.equations.rows.len() as u32;
            self.equations.pos_rows.extend(chunk.pos_rows.iter().map(|&idx| base_row + idx));
            chunk.pos_rows.clear();
            self.equations.rows.append(&mut chunk.rows);
        }
        #[cfg(test)]
        { self.narrow.last_chunks = actual_chunks; }
        true
    }

    /// Guarded per-body register solver for uncoupled 1-dynamic-body external rows (e.g. walking
    /// crowds with zero contacts). Each dynamic body solves its contiguous rows in registers and
    /// stops repeating sweeps once impulses reach a bitwise fixed point. Returns `false` if any
    /// row couples two dynamic bodies or a body's rows are non-contiguous.
    fn solve_uncoupled_external(&mut self, bodies: &mut Bodies, rows: &mut [Row], tick: Substep) -> bool {
        let body_count = bodies.pos.len();
        if self.body_stamp.len() < body_count {
            self.body_stamp.resize(body_count, 0);
        }
        self.stamp = self.stamp.wrapping_add(1);
        if self.stamp == 0 {
            self.body_stamp.fill(0);
            self.stamp = 1;
        }
        let stamp = self.stamp;
        let mut last_body = usize::MAX;
        for row in rows.iter() {
            let [a, b] = row.bodies;
            if !row.valid() || row.compliance != 0.0 || !bodies.live(a) || !bodies.live(b) { return false; }
            if row.magnitude_axes != 1 || row.position_target.is_some() || (row.min_impulse == f32::NEG_INFINITY && row.max_impulse == f32::INFINITY) { return false; }
            if tick.pair(bodies, [a, b]).is_none() { return false; }
            if bodies.meta[a].world != bodies.meta[b].world || bodies.meta[a].held || bodies.meta[b].held
                || !bodies.meta[a].prepared && !bodies.meta[b].prepared
                || (bodies.inv_mass[a] == 0.0 && bodies.inv_mass[b] == 0.0) {
                continue;
            }
            let dyn_a = bodies.inv_mass[a] > 0.0;
            let dyn_b = bodies.inv_mass[b] > 0.0;
            if a != b && dyn_a && dyn_b {
                return false;
            }
            if !(row.jacobian[0].linear.is_finite()
                && row.jacobian[0].angular.is_finite()
                && row.jacobian[1].linear.is_finite()
                && row.jacobian[1].angular.is_finite())
            {
                return false;
            }
            let d = if dyn_a { a } else { b };
            if d != last_body {
                if self.body_stamp[d] == stamp {
                    return false;
                }
                self.body_stamp[d] = stamp;
                last_body = d;
            }
        }

        #[cfg(debug_assertions)]
        let debug_oracle = (rows.to_vec(), bodies.velocity.linear.clone(), bodies.velocity.spin.clone());

        let mut cursor = 0usize;
        while cursor < rows.len() {
            let [a, b] = rows[cursor].bodies;
            if bodies.meta[a].world != bodies.meta[b].world || bodies.meta[a].held || bodies.meta[b].held
                || !bodies.meta[a].prepared && !bodies.meta[b].prepared
                || (bodies.inv_mass[a] == 0.0 && bodies.inv_mass[b] == 0.0) {
                rows[cursor].impulse = 0.0;
                cursor += 1;
                continue;
            }
            let d = if bodies.inv_mass[a] > 0.0 { a } else { b };
            let inv_m = bodies.inv_mass[d];
            let inv_i = bodies.inv_inertia[d];
            let mut vl = bodies.velocity.linear[d];
            let mut va = bodies.velocity.spin[d];
            self.single_eqs.clear();

            while cursor < rows.len() {
                let row = &mut rows[cursor];
                let [ra, rb] = row.bodies;
                if bodies.meta[ra].world != bodies.meta[rb].world || bodies.meta[ra].held || bodies.meta[rb].held
                    || !bodies.meta[ra].prepared && !bodies.meta[rb].prepared
                    || (bodies.inv_mass[ra] == 0.0 && bodies.inv_mass[rb] == 0.0) {
                    row.impulse = 0.0;
                    cursor += 1;
                    continue;
                }
                let rd = if bodies.inv_mass[ra] > 0.0 { ra } else { rb };
                if rd != d {
                    break;
                }
                bodies.meta[ra].constrained = true;
                bodies.meta[rb].constrained = true;
                let (jl, ja, static_lin, static_ang, static_mode) = if ra == rb {
                    let [first, second] = row.jacobian;
                    (first.linear + second.linear, first.angular + second.angular, 0.0, 0.0, 0u8)
                } else if rd == ra {
                    let s_vel = bodies.velocity.linear[rb];
                    let s_spin = bodies.velocity.spin[rb];
                    if s_vel == Vec3::ZERO && s_spin == Vec3::ZERO {
                        (row.jacobian[0].linear, row.jacobian[0].angular, 0.0, 0.0, 0u8)
                    } else {
                        (row.jacobian[0].linear, row.jacobian[0].angular,
                            row.jacobian[1].linear.dot(s_vel), row.jacobian[1].angular.dot(s_spin), 2u8)
                    }
                } else {
                    let s_vel = bodies.velocity.linear[ra];
                    let s_spin = bodies.velocity.spin[ra];
                    if s_vel == Vec3::ZERO && s_spin == Vec3::ZERO {
                        (row.jacobian[1].linear, row.jacobian[1].angular, 0.0, 0.0, 0u8)
                    } else {
                        (row.jacobian[1].linear, row.jacobian[1].angular,
                            row.jacobian[0].linear.dot(s_vel), row.jacobian[0].angular.dot(s_spin), 1u8)
                    }
                };
                let rl = jl * inv_m;
                let ra_vec = inv_i * ja;
                let denom = jl.dot(rl) + ja.dot(ra_vec);
                let mass = if denom > 0.0 { denom.recip() } else { 0.0 };
                let imp = row.impulse;
                if imp != 0.0 {
                    vl += rl * imp;
                    va += ra_vec * imp;
                }
                self.single_eqs.push(SingleEq {
                    row_index: cursor,
                    jl,
                    ja,
                    rl,
                    ra: ra_vec,
                    target: row.target,
                    min_impulse: row.min_impulse,
                    max_impulse: row.max_impulse,
                    mass,
                    impulse: imp,
                    static_lin,
                    static_ang,
                    static_mode,
                });
                cursor += 1;
            }

            for _ in 0..SWEEPS {
                let mut changed = false;
                for eq in &mut self.single_eqs {
                    let speed = match eq.static_mode {
                        0 => eq.jl.dot(vl) + eq.ja.dot(va),
                        1 => ((eq.static_lin + eq.static_ang) + eq.jl.dot(vl)) + eq.ja.dot(va),
                        _ => ((eq.jl.dot(vl) + eq.ja.dot(va)) + eq.static_lin) + eq.static_ang,
                    };
                    let old = eq.impulse;
                    let next = (old + (eq.target - speed) * eq.mass).clamp(eq.min_impulse, eq.max_impulse);
                    let delta = next - old;
                    eq.impulse = next;
                    if delta != 0.0 {
                        vl += eq.rl * delta;
                        va += eq.ra * delta;
                    }
                    if next.to_bits() != old.to_bits() {
                        changed = true;
                    }
                }
                if !changed {
                    break;
                }
            }

            bodies.velocity.linear[d] = vl;
            bodies.velocity.spin[d] = va;
            for eq in &self.single_eqs {
                rows[eq.row_index].impulse = eq.impulse;
            }
        }

        #[cfg(debug_assertions)]
        {
            let (mut ref_rows, ref_lin, ref_spin) = debug_oracle;
            let mut ref_vel = Velocities { linear: ref_lin, spin: ref_spin };
            let mut ref_eqs = Vec::new();
            for (index, row) in ref_rows.iter_mut().enumerate() {
                let [a, b] = row.bodies;
                if bodies.meta[a].world != bodies.meta[b].world || bodies.meta[a].held || bodies.meta[b].held
                    || !bodies.meta[a].prepared && !bodies.meta[b].prepared
                    || (bodies.inv_mass[a] == 0.0 && bodies.inv_mass[b] == 0.0) {
                    row.impulse = 0.0;
                    continue;
                }
                let mut constraint = *row;
                if a == b {
                    let [first, second] = constraint.jacobian;
                    constraint.jacobian = [Jacobian { linear: first.linear + second.linear, angular: first.angular + second.angular }, Jacobian::default()];
                }
                let response: [Jacobian; 2] = std::array::from_fn(|k| {
                    let id = constraint.bodies[k];
                    Jacobian { linear: constraint.jacobian[k].linear * bodies.inv_mass[id], angular: bodies.inv_inertia[id] * constraint.jacobian[k].angular }
                });
                let mut denominator = 0.0;
                for (j, r) in constraint.jacobian.iter().zip(&response) {
                    denominator += j.linear.dot(r.linear) + j.angular.dot(r.angular);
                }
                let mass = if denominator > 0.0 { denominator.recip() } else { 0.0 };
                ref_eqs.push((index, constraint, response, mass));
            }
            for (_, c, r, _) in &ref_eqs {
                let [a, b] = c.bodies;
                let d = c.impulse;
                if d != 0.0 {
                    ref_vel.linear[a] += r[0].linear * d;
                    ref_vel.spin[a] += r[0].angular * d;
                    ref_vel.linear[b] += r[1].linear * d;
                    ref_vel.spin[b] += r[1].angular * d;
                }
            }
            for _ in 0..SWEEPS {
                for (_, c, r, mass) in &mut ref_eqs {
                    let [a, b] = c.bodies;
                    let [ja, jb] = &c.jacobian;
                    let speed = ja.linear.dot(ref_vel.linear[a]) + ja.angular.dot(ref_vel.spin[a])
                        + jb.linear.dot(ref_vel.linear[b]) + jb.angular.dot(ref_vel.spin[b]);
                    let next = (c.impulse + (c.target - speed) * *mass).clamp(c.min_impulse, c.max_impulse);
                    let d = next - c.impulse;
                    c.impulse = next;
                    if d != 0.0 {
                        ref_vel.linear[a] += r[0].linear * d;
                        ref_vel.spin[a] += r[0].angular * d;
                        ref_vel.linear[b] += r[1].linear * d;
                        ref_vel.spin[b] += r[1].angular * d;
                    }
                }
            }
            for (index, c, _, _) in &ref_eqs {
                ref_rows[*index].impulse = c.impulse;
            }
            for i in 0..bodies.pos.len() {
                assert_eq!(bodies.velocity.linear[i].to_array().map(f32::to_bits), ref_vel.linear[i].to_array().map(f32::to_bits), "uncoupled linear mismatch on body {i}");
                assert_eq!(bodies.velocity.spin[i].to_array().map(f32::to_bits), ref_vel.spin[i].to_array().map(f32::to_bits), "uncoupled spin mismatch on body {i}");
            }
            for (i, (got, want)) in rows.iter().zip(&ref_rows).enumerate() {
                assert_eq!(got.impulse.to_bits(), want.impulse.to_bits(), "uncoupled impulse mismatch on row {i}");
            }
        }

        true
    }
}

#[inline]
fn invalidate_ends(equation: &ExternalEquation, versions: &mut Option<(&mut [u32], &mut u32)>) {
    if let Some((bodies, version)) = versions {
        for (id, flag) in equation.row.bodies.into_iter().zip([DYN_A, DYN_B]) {
            if equation.flags & flag != 0 {
                **version += 1;
                bodies[id] = **version;
            }
        }
    }
}

/// The last sweep leaves equality rows to the direct block. A change to a joint's
/// velocity or pose correction also invalidates contact gates at its dynamic ends.
fn sweep_scalar<const POSE: bool>(rows: &mut [(usize, ExternalEquation)], velocity: &mut Velocities,
    last: bool, versions: &mut Option<(&mut [u32], &mut u32)>) -> bool {
    let mut changed = false;
    for (_, equation) in rows {
        if last && equation.bilateral() { continue; }
        let (updated, wrote) = if POSE {
            let wrote = equation.solve_position(velocity);
            (wrote, wrote)
        } else { equation.solve(velocity) };
        changed |= updated;
        if wrote { invalidate_ends(equation, versions); }
    }
    changed
}

fn sweep_external<const POSE: bool>(rows: &mut [(usize, ExternalEquation)], blocks: &[ImpulseBlock],
    velocity: &mut Velocities, last: bool, mut versions: Option<(&mut [u32], &mut u32)>) -> bool {
    if POSE || blocks.is_empty() { return sweep_scalar::<POSE>(rows, velocity, last, &mut versions); }
    let mut changed = false;
    let mut start = 0;
    for block in blocks {
        changed |= sweep_scalar::<false>(&mut rows[start..block.first], velocity, last, &mut versions);
        let end = block.first + block.width;
        let group = &mut rows[block.first..end];
        let mut impulse = Vec3::ZERO;
        let mut residual = Vec3::ZERO;
        for (i, (_, equation)) in group.iter().enumerate() {
            impulse[i] = equation.row.impulse;
            residual[i] = equation.residual(velocity);
        }
        let radius = group[0].1.row.max_impulse;
        let free = impulse + block.inverse * residual;
        let bounded = if free.length_squared() > radius * radius {
            // Derive every component from the same point velocity before projecting.
            // In offset-cube-limits the X-only request also delivers positive Y
            // momentum. Normalizing the free block impulse gives too much Y.
            let mut trial = impulse;
            for (i, (_, equation)) in group.iter().enumerate() {
                trial[i] += equation.mass * residual[i];
            }
            trial.clamp_length_max(radius)
        } else { free };
        for (i, (_, equation)) in group.iter_mut().enumerate() {
            let (updated, wrote) = equation.set(bounded[i], velocity);
            changed |= updated;
            if wrote { invalidate_ends(equation, &mut versions); }
        }
        start = end;
    }
    changed | sweep_scalar::<false>(&mut rows[start..], velocity, last, &mut versions)
}

impl Equations {
    fn acquire_symbols(&mut self, pool: &mut SymbolPool) { self.direct.acquire(pool, &self.external); }

    fn release_symbols(&mut self, pool: &mut SymbolPool) { self.direct.release(pool); }

    fn save(&self, contacts: &mut Contacts, rows: &mut [Row]) {
        for (index, equation) in &self.external { rows[*index].impulse = equation.row.impulse; }
        for row in &self.rows {
            let cache = &mut contacts.current[row.pair as usize].1;
            let point = row.point as usize;
            let entries = if point == cache.points.len() { &mut cache.points[..cache.len] } else { std::slice::from_mut(&mut cache.points[point]) };
            let share = 1.0 / entries.len() as f32;
            let tangent = (Vec3::ZERO + row.t1 * row.t_impulse[0]) + row.t2 * row.t_impulse[1];
            for entry in entries {
                entry.normal = row.n_impulse * share;
                entry.tangent = tangent * share;
            }
        }
    }

    fn solve(&mut self, velocity: &mut Velocities, correction: &mut Velocities) {
        prepare_impulse_blocks(&self.external, &mut self.impulse_blocks);
        self.direct.factor(&mut self.external);
        for (_, equation) in &self.external { equation.apply(equation.row.impulse, velocity); }
        for row in &self.rows { row.apply_warm(velocity); }
        let use_row_gate = self.rows.len() >= ROW_GATE_THRESHOLD;
        let use_pos_gate = self.pos_rows.len() >= ROW_GATE_THRESHOLD;
        if use_row_gate || use_pos_gate {
            let n_bodies = velocity.linear.len().max(correction.linear.len());
            if self.body_ver.len() < n_bodies {
                self.body_ver.resize(n_bodies, 0);
            }
            let max_bumps = ((self.rows.len() + self.external.len()) * (SWEEPS + POSITION_SWEEPS) * 2).max(64) as u32;
            if self.ver_counter >= (u32::MAX >> 1).saturating_sub(max_bumps) {
                self.body_ver.fill(0);
                self.ver_counter = 1;
            }
        }
        if !use_row_gate {
            for sweep in 0..SWEEPS {
                let mut changed = sweep_external::<false>(&mut self.external, &self.impulse_blocks, velocity, sweep + 1 == SWEEPS, None);
                for row in &mut self.rows {
                    changed |= row.solve(velocity).0;
                }
                if !changed { break; }
            }
        } else {
            let body_ver = &mut self.body_ver;
            let ver = &mut self.ver_counter;
            // Sweep 0: evaluate every row and record compact 16-byte gates for already-converged rows.
            let mut changed = sweep_external::<false>(&mut self.external, &self.impulse_blocks, velocity, false, Some((body_ver, ver)));
            self.gates.clear();
            self.gates.reserve(self.rows.len());
            for row in &mut self.rows {
                let [a, b] = row.bodies;
                let (c, wrote) = row.solve(velocity);
                if wrote {
                    if row.flags & DYN_A != 0 { *ver += 1; body_ver[a as usize] = *ver; }
                    if row.flags & DYN_B != 0 { *ver += 1; body_ver[b as usize] = *ver; }
                }
                changed |= c;
                let (va, vb) = if !c && !wrote {
                    (body_ver[a as usize], body_ver[b as usize])
                } else {
                    (UNVERIFIED, UNVERIFIED)
                };
                self.gates.push(RowGate { a, b, va, vb });
            }
            if changed {
                for sweep in 1..SWEEPS {
                    let mut sweep_changed = sweep_external::<false>(&mut self.external, &self.impulse_blocks, velocity, sweep + 1 == SWEEPS, Some((body_ver, ver)));
                    for (idx, gate) in self.gates.iter_mut().enumerate() {
                        let a = gate.a as usize;
                        let b = gate.b as usize;
                        if gate.va == body_ver[a] && gate.vb == body_ver[b] {
                            continue;
                        }
                        let row = &mut self.rows[idx];
                        let (c, wrote) = row.solve(velocity);
                        if wrote {
                            if row.flags & DYN_A != 0 { *ver += 1; body_ver[a] = *ver; }
                            if row.flags & DYN_B != 0 { *ver += 1; body_ver[b] = *ver; }
                        }
                        sweep_changed |= c;
                        if !c && !wrote {
                            gate.va = body_ver[a];
                            gate.vb = body_ver[b];
                        } else {
                            gate.va = UNVERIFIED;
                        }
                    }
                    if !sweep_changed { break; }
                }
            }
        }
        self.direct.solve(&mut self.external, velocity, false);
        // Split position impulses never contribute to published velocities or restitution.
        if !self.pos_rows.is_empty() || self.external.iter().any(|(_, equation)| equation.row.position_target.is_some()) {
            if !use_pos_gate {
                for sweep in 0..POSITION_SWEEPS {
                    let mut changed = sweep_external::<true>(&mut self.external, &self.impulse_blocks, correction, sweep + 1 == POSITION_SWEEPS, None);
                    for &idx in &self.pos_rows {
                        let row = &mut self.rows[idx as usize];
                        let next = (row.correction + (row.bias - row.speed_axis(row.normal, row.n_ang_j, correction)) * row.correction_mass).max(0.0);
                        let delta = next - row.correction;
                        if delta != 0.0 || next.to_bits() != row.correction.to_bits() {
                            changed = true;
                            row.apply_axis(row.normal, row.n_ang_r, delta, correction);
                            row.correction = next;
                        }
                    }
                    if !changed { break; }
                }
            } else {
                let body_ver = &mut self.body_ver;
                let ver = &mut self.ver_counter;
                self.pos_gates.clear();
                self.pos_gates.reserve(self.pos_rows.len());
                let mut changed = sweep_external::<true>(&mut self.external, &self.impulse_blocks, correction, false, Some((body_ver, ver)));
                for &idx in &self.pos_rows {
                    let row = &mut self.rows[idx as usize];
                    let [a, b] = row.bodies;
                    let next = (row.correction + (row.bias - row.speed_axis(row.normal, row.n_ang_j, correction)) * row.correction_mass).max(0.0);
                    let delta = next - row.correction;
                    let active = delta != 0.0 || next.to_bits() != row.correction.to_bits();
                    if active {
                        changed = true;
                        row.apply_axis(row.normal, row.n_ang_r, delta, correction);
                        row.correction = next;
                        if delta != 0.0 {
                            if row.flags & DYN_A != 0 { *ver += 1; body_ver[a as usize] = *ver; }
                            if row.flags & DYN_B != 0 { *ver += 1; body_ver[b as usize] = *ver; }
                        }
                    }
                    let (va, vb) = if !active {
                        (body_ver[a as usize], body_ver[b as usize])
                    } else {
                        (UNVERIFIED, UNVERIFIED)
                    };
                    self.pos_gates.push(PosGate { row: idx, a, b, va, vb });
                }
                if changed {
                    for sweep in 1..POSITION_SWEEPS {
                        let mut sweep_changed = sweep_external::<true>(&mut self.external, &self.impulse_blocks, correction, sweep + 1 == POSITION_SWEEPS, Some((body_ver, ver)));
                        for gate in &mut self.pos_gates {
                            let a = gate.a as usize;
                            let b = gate.b as usize;
                            if gate.va == body_ver[a] && gate.vb == body_ver[b] {
                                continue;
                            }
                            let row = &mut self.rows[gate.row as usize];
                            let next = (row.correction + (row.bias - row.speed_axis(row.normal, row.n_ang_j, correction)) * row.correction_mass).max(0.0);
                            let delta = next - row.correction;
                            let active = delta != 0.0 || next.to_bits() != row.correction.to_bits();
                            if active {
                                sweep_changed = true;
                                row.apply_axis(row.normal, row.n_ang_r, delta, correction);
                                row.correction = next;
                                if delta != 0.0 {
                                    if row.flags & DYN_A != 0 { *ver += 1; body_ver[a] = *ver; }
                                    if row.flags & DYN_B != 0 { *ver += 1; body_ver[b] = *ver; }
                                }
                                gate.va = UNVERIFIED;
                            } else {
                                gate.va = body_ver[a];
                                gate.vb = body_ver[b];
                            }
                        }
                        if !sweep_changed { break; }
                    }
                }
            }
        }
        self.direct.solve(&mut self.external, correction, true);
        self.direct.finish_pose(&self.external, velocity, correction);
    }
}

// Keep small scenes and single-dominant-island piles on the calling thread. Each independent batch
// keeps its own dense velocities and generation-stamped remap table so gather and solve both run
// in parallel with zero false sharing while preserving exact row order within every island.
#[derive(Default)]
struct Batch {
    equations: Equations,
    global: Vec<usize>,
    local: Vec<(u32, u32)>,
    stamp: u32,
    velocity: Velocities,
    correction: Velocities,
}

impl Batch {
    fn gather(&mut self, bodies: &Bodies) {
        if self.local.len() < bodies.pos.len() {
            self.local.resize(bodies.pos.len(), (0, 0));
        }
        self.stamp = self.stamp.wrapping_add(1);
        if self.stamp == 0 {
            self.local.fill((0, 0));
            self.stamp = 1;
        }
        let stamp = self.stamp;
        self.global.clear();
        let mut resolve = |body: usize| {
            let entry = &mut self.local[body];
            if entry.0 != stamp {
                let slot = self.global.len();
                *entry = (stamp, slot as u32);
                self.global.push(body);
                slot
            } else {
                entry.1 as usize
            }
        };
        for (_, equation) in &mut self.equations.external {
            equation.row.bodies = equation.row.bodies.map(&mut resolve);
        }
        for row in &mut self.equations.rows {
            let a = resolve(row.bodies[0] as usize) as u32;
            let b = resolve(row.bodies[1] as usize) as u32;
            row.bodies = [a, b];
        }
        self.velocity.linear.clear();
        self.velocity.spin.clear();
        self.correction.linear.clear();
        self.correction.spin.clear();
        self.velocity.linear.reserve(self.global.len());
        self.velocity.spin.reserve(self.global.len());
        self.correction.linear.reserve(self.global.len());
        self.correction.spin.reserve(self.global.len());
        for &global in &self.global {
            self.velocity.linear.push(bodies.velocity.linear[global]);
            self.velocity.spin.push(bodies.velocity.spin[global]);
            self.correction.linear.push(bodies.correction.linear[global]);
            self.correction.spin.push(bodies.correction.spin[global]);
        }
    }

    fn scatter(&self, bodies: &mut Bodies) {
        for (local, &global) in self.global.iter().enumerate() {
            if bodies.inv_mass[global] == 0.0 { continue; }
            bodies.velocity.linear[global] = self.velocity.linear[local];
            bodies.velocity.spin[global] = self.velocity.spin[local];
            bodies.correction.linear[global] = self.correction.linear[local];
            bodies.correction.spin[global] = self.correction.spin[local];
        }
    }
}

#[derive(Default)]
struct Parallel {
    work: Vec<usize>,
    roots: Vec<usize>,
    assigned: Vec<usize>,
    load: Vec<usize>,
    batches: Vec<Batch>,
    last_batches: usize,
}

// A direct pass visits each equality in forward and backward substitution.
// Count those traversals for each solve alongside the projected sweeps.
const fn external_work(bilateral: bool, pose: bool) -> usize {
    let substitutions = 2 * bilateral as usize * (1 + pose as usize);
    parallel::SOLVER_EXT_ROW_WORK + POSITION_SWEEPS * pose as usize + substitutions
}

impl Parallel {
    #[inline(never)]
    fn solve(&mut self, bodies: &mut Bodies, islands: &mut Islands, equations: &mut Equations, contacts: &mut Contacts, rows: &mut [Row],
        symbols: &mut SymbolPool) -> bool {
        self.last_batches = 0;
        let upper_work = equations.rows.len() * (parallel::SOLVER_CONTACT_ROW_WORK + parallel::SOLVER_CONTACT_BIAS_WORK)
            + equations.external.len() * external_work(true, true);
        if upper_work < parallel::SOLVER_MIN_TOTAL_WORK { return false; }
        let max_workers = parallel::active_workers();
        if max_workers < 2 { return false; }

        self.work.resize(bodies.pos.len(), 0);
        self.roots.clear();
        let mut total_work = 0usize;
        let mut largest_work = 0usize;
        let mut root = |[a, b]: [usize; 2]| islands.root(if bodies.inv_mass[a] != 0.0 { a } else { b });
        for row in &equations.rows {
            let id = root([row.bodies[0] as usize, row.bodies[1] as usize]);
            if self.work[id] == 0 { self.roots.push(id); }
            let w = parallel::SOLVER_CONTACT_ROW_WORK + usize::from(row.bias > 0.0) * parallel::SOLVER_CONTACT_BIAS_WORK;
            self.work[id] += w;
            total_work += w;
            if self.work[id] > largest_work { largest_work = self.work[id]; }
        }
        for (_, equation) in &equations.external {
            let id = root(equation.row.bodies);
            if self.work[id] == 0 { self.roots.push(id); }
            let work = external_work(equation.bilateral(), equation.row.position_target.is_some());
            self.work[id] += work;
            total_work += work;
            if self.work[id] > largest_work { largest_work = self.work[id]; }
        }
        let plan = parallel::plan_solver(total_work, largest_work, self.roots.len(), max_workers);
        if plan.workers < 2 {
            for &id in &self.roots { self.work[id] = 0; }
            return false;
        }
        // Longest-processing-time-first balancing by work (not row count) with deterministic tie-break.
        self.roots.sort_unstable_by_key(|&id| (Reverse(self.work[id]), id));
        self.assigned.resize(bodies.pos.len(), 0);
        self.load.clear();
        self.load.resize(plan.batches, 0);
        for &id in &self.roots {
            let job = self.load.iter().enumerate().min_by_key(|(_, load)| **load).expect("at least two batches").0;
            self.load[job] += self.work[id];
            self.assigned[id] = job;
            self.work[id] = 0;
        }
        if self.batches.len() < plan.batches { self.batches.resize_with(plan.batches, Batch::default); }
        let batches = &mut self.batches[..plan.batches];
        for batch in &mut *batches {
            batch.equations.rows.clear();
            batch.equations.pos_rows.clear();
            batch.equations.external.clear();
        }
        for row in equations.rows.drain(..) {
            let batch = self.assigned[root([row.bodies[0] as usize, row.bodies[1] as usize])];
            let eqs = &mut batches[batch].equations;
            if row.bias > 0.0 {
                eqs.pos_rows.push(eqs.rows.len() as u32);
            }
            eqs.rows.push(row);
        }
        equations.pos_rows.clear();
        for entry in equations.external.drain(..) {
            let batch = self.assigned[root(entry.1.row.bodies)];
            batches[batch].equations.external.push(entry);
        }
        // Lease each mechanism on the caller before workers remap body indices.
        for batch in &mut *batches { batch.equations.acquire_symbols(symbols); }
        let bodies_ref: &Bodies = bodies;
        parallel::par_for_each_mut(batches, plan.workers, |_, batch| {
            batch.gather(bodies_ref);
            batch.equations.solve(&mut batch.velocity, &mut batch.correction);
        });
        for batch in batches {
            batch.equations.release_symbols(symbols);
            batch.scatter(bodies);
            batch.equations.save(contacts, rows);
        }
        self.last_batches = plan.batches;
        true
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{InstanceId, world::{gravity::Body, physics::{body::Collider, broad::Broad, collide::{Pose, Shape}, contact::Material, sleep::Sleep}}};
    use glam::Mat3;

    #[test]
    fn articulated_midpoint_block_conditions_kinetic_and_pose_axes_independently() {
        let world = InstanceId { index: 0, generation: 1 };
        let mut bodies = Bodies::default();
        for (index, mass, inertia) in [(1, 8.0, Vec3::new(1.0, 0.5, 0.25)), (2, 3.0, Vec3::ONE)] {
            bodies.add(world, &[InstanceId { index, generation: 1 }], Body { mass, centre: Vec3::ZERO, inertia: Mat3::from_diagonal(inertia) }, false);
        }
        let arm = 3.0 * Vec3::X;
        let bounds = [f32::NEG_INFINITY, f32::INFINITY];
        for (one_body, reaction) in [(true, false), (false, false), (false, true)] {
            let mut rows = [Vec3::X, Vec3::Y, Vec3::Z].map(|axis| {
                let mut row = if one_body {
                    Row::single(0, Jacobian { linear: axis, angular: arm.cross(axis) }, 3.0, bounds)
                } else {
                    let mut row = Row::point([0, 1], [arm, Vec3::ZERO], axis, 3.0, bounds);
                    if !reaction { row.jacobian[1] = Jacobian::default(); }
                    row
                };
                row.position_target = Some(-2.0);
                row
            });
            Row::use_midpoint_block(&mut rows);
            let mut block = rows.into_iter().enumerate().map(|(i, row)| (i + 1, ExternalEquation::new(row, &bodies, 1.0 / 240.0))).collect::<Vec<_>>();
            block[1].0 = 0;
            condition_midpoint_block(&mut block);
            assert!(block.iter().all(|(_, eq)| eq.softness == 0.0 && !eq.needs_joint_pose_mass()));
            block[1].0 = 2;
            condition_midpoint_block(&mut block);
            let added = if reaction { 1.0 / 3.0 } else { 0.0 };
            let added_pose = if reaction { 3.0f32.powf(-0.3) } else { 0.0 };
            let scale = 8.0f32.powf(0.7);
            let velocity_softness = 1e-5 * (18.125 + added);
            let position_softness = 0.001 * (scale * 1.025 + added_pose);
            for ((_, eq), rotation) in block.iter().zip([0.0, 36.0, 18.0]) {
                assert!(eq.needs_joint_pose_mass());
                assert!((eq.softness - velocity_softness).abs() < 1e-9);
                assert!((eq.pose_softness() - position_softness).abs() < 2e-9);
                let kinetic = 0.125 + rotation + added;
                let pose = scale * (0.125 + 0.05 * rotation) + added_pose;
                assert!((eq.mass * (kinetic + velocity_softness) - 1.0).abs() < 2e-6);
                assert!((eq.pose_mass().0 * (pose + position_softness) - 1.0).abs() < 2e-6);
            }
        }
    }

    #[test]
    fn rigid_physics_vector_limit_invalidates_both_contact_ends_only_on_a_write() {
        let world = InstanceId { index: 0, generation: 1 };
        let mut bodies = Bodies::default();
        for index in 1..=2 {
            bodies.add(world, &[InstanceId { index, generation: 1 }],
                Body { mass: 1.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, false);
        }
        let mut equations = [(Vec3::X, 12.0), (Vec3::Y, 16.0)].map(|(axis, target)| {
            let row = Row::point([0, 1], [Vec3::ZERO; 2], axis, target, [-5.0, 5.0]);
            ExternalEquation::new(row, &bodies, 1.0 / 60.0)
        }).into_iter().enumerate().collect::<Vec<_>>();
        equations[0].1.row.magnitude_axes = 2;
        equations[1].1.row.magnitude_axes = 0;
        let mut blocks = Vec::new();
        prepare_impulse_blocks(&equations, &mut blocks);
        let mut versions = [0; 2];
        let mut clock = 0;
        assert!(sweep_external::<false>(&mut equations, &blocks, &mut bodies.velocity, false, Some((&mut versions, &mut clock))));
        let expected = Vec3::new(3.0, 4.0, 0.0);
        assert_eq!(bodies.velocity.linear[..], [-expected, expected]);
        assert!(versions.iter().all(|version| *version > 0));
        let written = (versions, clock);
        assert!(!sweep_external::<false>(&mut equations, &blocks, &mut bodies.velocity, false, Some((&mut versions, &mut clock))));
        assert_eq!((versions, clock), written);
    }

    #[test]
    fn articulated_split_skips_unrepresentable_impulses_and_keeps_finite_caps() {
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        let mut bodies = Bodies::default();
        bodies.add(world, &[part], Body { mass: 8.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, false);
        let mut row = Row::single(0, Jacobian { linear: Vec3::X, ..Jacobian::default() }, 0.0,
            [f32::NEG_INFINITY, f32::INFINITY]);
        row.position_target = Some(f32::MAX);
        let mut equation = ExternalEquation::new(row, &bodies, 1.0 / 60.0);
        assert!(!equation.solve_position(&mut bodies.correction));
        assert_eq!(bodies.correction.linear[0], Vec3::ZERO);
        assert_eq!(bodies.correction.spin[0], Vec3::ZERO);
        assert_eq!(equation.position_impulse, 0.0);

        equation.row.max_impulse = 2.0;
        assert!(equation.solve_position(&mut bodies.correction));
        assert_eq!(bodies.correction.linear[0], Vec3::X * 0.25);
        assert_eq!(bodies.velocity.linear[0], Vec3::ZERO);
    }

    #[test]
    fn rigid_physics_normal_response_matches_the_measured_gravity_residual() {
        let gravity_step = -196.2 / 60.0;
        let before = -32.0;
        let after = contact_speed(before + gravity_step, gravity_step, 0.5);
        assert!((after - (0.4985 * 32.0 - 0.00327)).abs() < 3.4e-6);
        assert!((contact_speed(-32.0, 0.0, 0.0) + 0.03199959).abs() < 1e-6);
        assert!(contact_speed(-0.999, 0.0, 1.0) < 0.0);
        assert!((contact_speed(-1.0, 0.0, 1.0) - 0.998).abs() < 1e-6);
        let support = 0.001 * gravity_step / 0.999;
        assert!((contact_speed(support + gravity_step, gravity_step, 1.0) - support).abs() < 1e-8);
    }

    #[test]
    fn rigid_physics_parallel_islands_match_a_serial_solve_with_a_shared_anchor() {
        let row_count = parallel::SOLVER_MIN_TOTAL_WORK / parallel::SOLVER_EXT_ROW_WORK + 128;
        let run = |threads| {
            let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
            pool.install(|| {
                let mut bodies = Bodies::default();
                let mut rows = Vec::new();
                let mut point_starts = Vec::new();
                let world = InstanceId { index: 0, generation: 1 };
                for i in 0..=row_count {
                    let part = InstanceId { index: i as u32 + 1, generation: 1 };
                    bodies.add(world, &[part], Body { mass: 2.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, i == 0);
                    if i == 0 { continue; }
                    bodies.meta[i].prepared = true;
                    let a = if i % 2 == 0 { i - 1 } else { 0 };
                    let mut row = Row::point([a, i], [Vec3::Y, Vec3::Z], Vec3::X, 2.0, [-100.0, 100.0]);
                    row.impulse = i as f32 * 0.001;
                    rows.push(row);
                    if i % 127 == 0 {
                        point_starts.push(rows.len());
                        for (mut pin, speed) in Row::pivot([a, i], [Vec3::Y, Vec3::Z]).into_iter().zip([3.0, -2.0, 1.0]) {
                            pin.mechanism = Some(part);
                            pin.position_target = Some(speed);
                            rows.push(pin);
                        }
                    }
                }
                bodies.velocity.linear[0] = Vec3::X * 7.0;
                let mut islands = Islands::default();
                islands.begin(bodies.pos.len(), &bodies.awake);
                let mut solver = Solver::default();
                solver.step(&mut bodies, &mut Contacts::default(), &mut islands, &mut rows, &point_starts, Substep { index: 0, dt: 1.0 / 240.0, gravity: Vec3::ZERO });
                assert_eq!(bodies.velocity.linear[0], Vec3::X * 7.0);
                assert_ne!(bodies.correction.linear[127], Vec3::ZERO);
                if threads == 1 {
                    assert_eq!(solver.parallel.last_batches, 0);
                } else {
                    assert!(solver.parallel.last_batches >= 2);
                }
                (
                    bodies.velocity.linear.iter().map(|v| v.to_array().map(f32::to_bits)).collect::<Vec<_>>(),
                    bodies.velocity.spin.iter().map(|v| v.to_array().map(f32::to_bits)).collect::<Vec<_>>(),
                    bodies.correction.linear.iter().map(|v| v.to_array().map(f32::to_bits)).collect::<Vec<_>>(),
                    bodies.correction.spin.iter().map(|v| v.to_array().map(f32::to_bits)).collect::<Vec<_>>(),
                    rows.iter().map(|r| r.impulse.to_bits()).collect::<Vec<_>>(),
                )
            })
        };
        let baseline = run(1);
        for threads in [2, 4, 8] {
            assert_eq!(baseline, run(threads), "solver mismatch at {threads} workers");
        }
    }

    #[test]
    fn rigid_physics_512_uncoupled_rows_and_skewed_islands_stay_serial() {
        let pool = rayon::ThreadPoolBuilder::new().num_threads(8).build().unwrap();
        pool.install(|| {
            // 512 uncoupled external rows (movers-grouped): must stay strictly serial.
            let mut bodies = Bodies::default();
            let world = InstanceId { index: 0, generation: 1 };
            let mut rows = Vec::new();
            for i in 0..192 {
                let part = InstanceId { index: i as u32 + 1, generation: 1 };
                bodies.add(world, &[part], Body { mass: 2.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, false);
                bodies.meta[i].prepared = true;
            }
            for i in 0..512 {
                let body = i % 192;
                rows.push(Row::single(body, Jacobian { linear: Vec3::X, angular: Vec3::ZERO }, 12.0, [-100.0, 100.0]));
            }
            let mut islands = Islands::default();
            islands.begin(bodies.pos.len(), &bodies.awake);
            let mut solver = Solver::default();
            solver.step(&mut bodies, &mut Contacts::default(), &mut islands, &mut rows, &[], Substep { index: 0, dt: 1.0 / 240.0, gravity: Vec3::ZERO });
            assert_eq!(solver.parallel.last_batches, 0);

            // Skewed islands: one 7,000-row chain (84k >= 80k total) + 12 tiny 1-row islands -> off-critical work too small -> serial.
            let mut bodies = Bodies::default();
            let mut rows = Vec::new();
            let chain_len = 7001;
            for i in 0..(chain_len + 12) {
                let part = InstanceId { index: i as u32 + 1, generation: 1 };
                bodies.add(world, &[part], Body { mass: 2.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, false);
                bodies.meta[i].prepared = true;
            }
            for i in 1..chain_len {
                rows.push(Row::point([i - 1, i], [Vec3::X, -Vec3::X], Vec3::X, 0.5, [-100.0, 100.0]));
            }
            for i in chain_len..(chain_len + 12) {
                rows.push(Row::single(i, Jacobian { linear: Vec3::Y, angular: Vec3::ZERO }, 1.0, [-50.0, 50.0]));
            }
            let mut islands = Islands::default();
            islands.begin(bodies.pos.len(), &bodies.awake);
            solver.step(&mut bodies, &mut Contacts::default(), &mut islands, &mut rows, &[], Substep { index: 0, dt: 1.0 / 240.0, gravity: Vec3::ZERO });
            assert_eq!(solver.parallel.last_batches, 0);
        });
    }

    #[test]
    fn rigid_physics_parallel_narrowphase_and_broadphase_bit_identical_across_workers() {
        let run = |threads| {
            let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
            pool.install(|| {
                let _step = parallel::begin_step();
                let mut bodies = Bodies::default();
                let world = InstanceId { index: 0, generation: 1 };
                let mat = Material::from_properties([0.7, 0.5, 0.2, 1.0, 1.0, 0.0]);
                // Static floor + 600 overlapping dynamic boxes + 40 resting boxes.
                let floor_part = InstanceId { index: 1, generation: 1 };
                let floor_id = bodies.add(world, &[floor_part], Body { mass: 1.0, centre: Vec3::new(0.0, -0.5, 0.0), inertia: Mat3::IDENTITY }, true);
                bodies.part_pose.push(Pose::IDENTITY);
                bodies.shapes.push(Collider {
                    body: floor_id, part: floor_part, serial: floor_part.index, entered: 0, collidable: true, can_touch: true, interested: false,
                    shape: Shape::Box { half: Vec3::new(200.0, 0.5, 200.0) },
                    local: Pose::IDENTITY, from_body: Pose::IDENTITY, pose: Pose { pos: Vec3::new(0.0, -0.5, 0.0), rot: Mat3::IDENTITY },
                    part_index: 0, centre: Vec3::ZERO, half: Vec3::new(200.0, 0.5, 200.0), group: 1, mask: u32::MAX, material: mat,
                });
                bodies.part_shapes.push(0..1);
                bodies.meta[floor_id].shapes = 0..1;

                for idx in 0..640usize {
                    let col = idx % 10;
                    let row = (idx / 10) % 16;
                    let layer = idx / 160;
                    let pos = Vec3::new(col as f32 * 0.55, 0.45 + layer as f32 * 0.9, row as f32 * 0.9);
                    let part = InstanceId { index: idx as u32 + 2, generation: 1 };
                    let id = bodies.add(world, &[part], Body { mass: 1.0, centre: pos, inertia: Mat3::IDENTITY }, false);
                    bodies.meta[id].prepared = true;
                    bodies.velocity.linear[id] = Vec3::new(0.1 * (col as f32 - 10.0), -2.0, 0.05 * row as f32);
                    let shape_idx = bodies.shapes.len();
                    let part_idx = bodies.part_pose.len();
                    bodies.part_pose.push(Pose::IDENTITY);
                    let half = Vec3::splat(0.5);
                    let shape = if idx % 17 == 0 { Shape::Wedge { half } } else { Shape::Box { half } };
                    bodies.shapes.push(Collider {
                        body: id, part, serial: part.index, entered: 0, collidable: idx != 0 && idx != 2, can_touch: true, interested: idx <= 2,
                        shape, local: Pose::IDENTITY, from_body: Pose::IDENTITY,
                        pose: Pose { pos, rot: Mat3::IDENTITY }, part_index: part_idx, centre: Vec3::ZERO, half,
                        group: 1, mask: if idx == 0 { 0 } else { u32::MAX }, material: mat,
                    });
                    bodies.part_shapes.push(shape_idx..shape_idx + 1);
                    bodies.meta[id].shapes = shape_idx..shape_idx + 1;
                }
                let mut sleep = Sleep::default();
                sleep.reserve(bodies.pos.len());
                let mut sleep_islands = Islands::default();
                sleep_islands.begin(bodies.pos.len(), &bodies.awake);
                // Put the last 40 overlapping boxes into the resting tree so parallel broadphase
                // also exercises `resting.overlaps` and deterministic `wake` order.
                for id in (bodies.pos.len() - 40)..bodies.pos.len() {
                    bodies.velocity.linear[id] = Vec3::ZERO;
                    bodies.meta[id].last_linear = Vec3::ZERO;
                    bodies.meta[id].contact = true;
                    bodies.meta[id].quiet = 1.0;
                }
                assert!(sleep.finish(&mut bodies, &mut sleep_islands, 1.0 / 60.0, Vec3::ZERO));
                bodies.awake.retain(|&id| !sleep.sleeping(id));
                let mut broad = Broad::default();
                broad.topology(&bodies);
                broad.sleeping_changed(&bodies, &mut sleep);
                let sweep = |broad: &mut Broad, groups| broad.find(&bodies, 1.0 / 60.0, MARGIN, Some(Vec3::NEG_Y * 196.2), groups);
                sweep(&mut broad, None);
                assert!(broad.touch_pairs.is_empty());
                let solid = broad.pairs.clone();
                let waking = broad.wake.clone();
                let indices = |pairs: &[super::super::broad::Pair]| pairs.iter().map(|p| (p.0, p.1)).collect::<Vec<_>>();
                sweep(&mut broad, Some(false));
                let unrestricted = indices(&broad.touch_pairs);
                assert!(unrestricted.contains(&(0, 1)) && unrestricted.contains(&(0, 2)) && unrestricted.contains(&(0, 3)));
                sweep(&mut broad, Some(true));
                let restricted = indices(&broad.touch_pairs);
                assert!(!restricted.contains(&(0, 1)) && restricted.contains(&(0, 2)) && restricted.contains(&(0, 3)));
                assert!(solid == broad.pairs && waking == broad.wake);
                assert!(broad.pairs.contains(&super::super::broad::Pair(0, 2)));
                assert!(!broad.pairs.iter().any(|p| p.0 == 1 || p.1 == 1 || p.0 == 3 || p.1 == 3));
                assert!(broad.pairs.len() >= 1500);
                assert!(!broad.wake.is_empty());
                if threads == 1 {
                    assert_eq!(broad.last_chunks, 0);
                } else {
                    assert!(broad.last_chunks >= 2, "expected parallel broadphase at {threads} workers");
                }

                let mut contacts = Contacts::default();
                contacts.pairs(&broad.pairs);
                let mut islands = Islands::default();
                islands.begin(bodies.pos.len(), &bodies.awake);
                let mut solver = Solver::default();
                solver.step(&mut bodies, &mut contacts, &mut islands, &mut [], &[], Substep { index: 0, dt: 1.0 / 240.0, gravity: Vec3::NEG_Y * 196.2 });
                if threads == 1 {
                    assert_eq!(solver.narrow.last_chunks, 0);
                } else {
                    assert!(solver.narrow.last_chunks >= 2, "expected parallel narrowphase at {threads} workers");
                }

                let pairs_bits: Vec<(usize, usize)> = broad.pairs.iter().map(|p| (p.0, p.1)).collect();
                let wake_bits = broad.wake.clone();
                let lin_bits: Vec<[u32; 3]> = bodies.velocity.linear.iter().map(|v| v.to_array().map(f32::to_bits)).collect();
                let spin_bits: Vec<[u32; 3]> = bodies.velocity.spin.iter().map(|v| v.to_array().map(f32::to_bits)).collect();
                let corr_bits: Vec<[u32; 3]> = bodies.correction.linear.iter().map(|v| v.to_array().map(f32::to_bits)).collect();
                (pairs_bits, unrestricted, restricted, wake_bits, lin_bits, spin_bits, corr_bits)
            })
        };
        let baseline = run(1);
        for threads in [2, 4, 8] {
            assert_eq!(baseline, run(threads), "broadphase/narrowphase/solver mismatch at {threads} workers");
        }
    }

    #[test]
    fn rigid_physics_uncoupled_external_register_pass_is_bit_identical_to_full_pgs() {
        let world = InstanceId { index: 0, generation: 1 };
        let make = |conveyor: Vec3| {
            let mut bodies = Bodies::default();
            // Static floor at body 0 (optionally moving as a conveyor)
            bodies.add(world, &[InstanceId { index: 1, generation: 1 }], Body { mass: 100.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, true);
            bodies.velocity.linear[0] = conveyor;
            bodies.velocity.spin[0] = if conveyor == Vec3::ZERO { Vec3::ZERO } else { Vec3::new(0.0, 0.25, 0.0) };
            let mut rows = Vec::new();
            for i in 1..=200 {
                let inertia = Mat3::from_cols(
                    Vec3::new(3.0, 0.2, 0.0),
                    Vec3::new(0.2, 2.5, -0.15),
                    Vec3::new(0.0, -0.15, 4.0),
                );
                bodies.add(world, &[InstanceId { index: i as u32 + 1, generation: 1 }], Body { mass: 12.0 + (i % 5) as f32, centre: Vec3::new(i as f32 * 4.0, 3.0, 0.0), inertia }, false);
                bodies.meta[i].prepared = true;
                bodies.velocity.linear[i] = Vec3::new(14.5, -0.8, 0.3 * (i % 3) as f32);
                bodies.velocity.spin[i] = Vec3::new(0.1, -0.4, 0.05);
                // 6 walker-style rows per body: support on floor, 2 planar traction rows, 3 angular rows
                let mut r0 = Row::point([0, i], [Vec3::new(i as f32 * 4.0, 0.0, 0.0), Vec3::new(0.0, -3.0, 0.0)], Vec3::Y, 0.2, [0.0, 500.0]);
                r0.impulse = 8.0;
                let mut r1 = Row::point([0, i], [Vec3::ZERO, Vec3::new(0.0, -2.5, 0.1)], Vec3::X, 16.0, [-30.0, 30.0]);
                r1.impulse = 1.25;
                let mut r2 = Row::point([0, i], [Vec3::ZERO, Vec3::new(0.1, -2.5, 0.0)], Vec3::Z, 0.0, [-30.0, 30.0]);
                r2.impulse = -0.5;
                let r3 = Row::single(i, Jacobian { linear: Vec3::ZERO, angular: Vec3::X }, 0.0, [-50.0, 50.0]);
                let mut r4 = Row::single(i, Jacobian { linear: Vec3::ZERO, angular: Vec3::Y }, 0.6, [-12.0, 12.0]);
                r4.impulse = 0.2;
                let r5 = Row::single(i, Jacobian { linear: Vec3::ZERO, angular: Vec3::Z }, 0.0, [-50.0, 50.0]);
                rows.extend([r0, r1, r2, r3, r4, r5]);
            }
            (bodies, rows)
        };

        for conveyor in [Vec3::ZERO, Vec3::new(5.0, 0.0, -2.0)] {
            let (mut fast_bodies, mut fast_rows) = make(conveyor);
            let (mut ref_bodies, mut ref_rows) = make(conveyor);
            let mut islands = Islands::default();
            islands.begin(fast_bodies.pos.len(), &fast_bodies.awake);
            let mut solver = Solver::default();
            solver.step(&mut fast_bodies, &mut Contacts::default(), &mut islands, &mut fast_rows, &[], Substep { index: 0, dt: 1.0 / 240.0, gravity: Vec3::ZERO });

            // Reference: full 12-sweep serial PGS through Equations without the fast path
            let mut eqs = Equations::default();
            for (index, row) in ref_rows.iter_mut().enumerate() {
                let mut constraint = *row;
                let [a, b] = constraint.bodies;
                if a == b {
                    let [first, second] = constraint.jacobian;
                    constraint.jacobian = [Jacobian { linear: first.linear + second.linear, angular: first.angular + second.angular }, Jacobian::default()];
                }
                eqs.external.push((index, ExternalEquation::new(constraint, &ref_bodies, 1.0 / 240.0)));
            }
            for (_, eq) in &eqs.external { eq.apply(eq.row.impulse, &mut ref_bodies.velocity); }
            for _ in 0..SWEEPS {
                for (_, eq) in &mut eqs.external { eq.solve(&mut ref_bodies.velocity); }
            }
            eqs.save(&mut Contacts::default(), &mut ref_rows);

            for i in 0..fast_bodies.pos.len() {
                assert_eq!(fast_bodies.velocity.linear[i].to_array().map(f32::to_bits), ref_bodies.velocity.linear[i].to_array().map(f32::to_bits));
                assert_eq!(fast_bodies.velocity.spin[i].to_array().map(f32::to_bits), ref_bodies.velocity.spin[i].to_array().map(f32::to_bits));
            }
            for (got, want) in fast_rows.iter().zip(&ref_rows) {
                assert_eq!(got.impulse.to_bits(), want.impulse.to_bits());
            }
        }
    }

    #[test]
    fn rigid_physics_row_gate_matches_ungated_pgs_bit_for_bit() {
        let world = InstanceId { index: 0, generation: 1 };
        let build_scene = || {
            let mut bodies = Bodies::default();
            // Body 0: stationary floor, Body 1: moving conveyor
            bodies.add(world, &[InstanceId { index: 1, generation: 1 }], Body { mass: 100.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, true);
            bodies.add(world, &[InstanceId { index: 2, generation: 1 }], Body { mass: 100.0, centre: Vec3::new(0.0, 0.0, 10.0), inertia: Mat3::IDENTITY }, true);
            bodies.velocity.linear[1] = Vec3::new(4.0, 0.0, -1.5);
            for i in 2..62 {
                let inertia = Mat3::from_cols(
                    Vec3::new(1.5, 0.1, 0.0),
                    Vec3::new(0.1, 2.0, -0.05),
                    Vec3::new(0.0, -0.05, 1.2),
                );
                bodies.add(
                    world,
                    &[InstanceId { index: i as u32 + 1, generation: 1 }],
                    Body { mass: 2.0 + (i % 4) as f32 * 0.5, centre: Vec3::new(i as f32 * 0.6, 1.5, 0.0), inertia },
                    false,
                );
                bodies.meta[i].prepared = true;
                // Only front bodies move initially; tail bodies rest at warm-started equilibrium.
                if i < 12 {
                    bodies.velocity.linear[i] = Vec3::new(2.5 - i as f32 * 0.2, -0.4, 0.1 * (i % 3) as f32);
                    bodies.velocity.spin[i] = Vec3::new(0.0, 0.0, -0.8);
                } else {
                    bodies.velocity.linear[i] = Vec3::new(0.0, -0.8175, 0.0);
                }
            }
            let mut eqs = Equations::default();
            let dt = 1.0 / 240.0;
            let mut pair_id = 0usize;
            for i in 2..62 {
                let floor = if i % 10 == 0 { 1 } else { 0 };
                let normal = Vec3::Y;
                let t1 = normal.any_orthonormal_vector();
                let t2 = normal.cross(t1);
                let pb = PairBuild::new(&bodies, floor, i, normal, t1, t2, 0.75, 0.0, normal.dot(Vec3::NEG_Y * 196.2 * dt), dt, pair_id);
                pair_id += 1;
                for pt in 0..2 {
                    let off = Vec3::new(if pt == 0 { -0.15 } else { 0.15 }, -1.5, 0.0);
                    let warm = if i >= 12 { Impulse { feature: pt as u32, normal: 0.85, ..Default::default() } } else { Impulse::default() };
                    let depth = if i % 3 == 0 { 0.08 } else { 0.01 };
                    let row = ContactRow::build(&pb, &bodies, [Vec3::ZERO, off], depth, warm, pt, None);
                    if row.bias > 0.0 {
                        eqs.pos_rows.push(eqs.rows.len() as u32);
                    }
                    eqs.rows.push(row);
                }
                if i + 1 < 62 {
                    let normal = Vec3::X;
                    let t1 = normal.any_orthonormal_vector();
                    let t2 = normal.cross(t1);
                    let pb = PairBuild::new(&bodies, i, i + 1, normal, t1, t2, 0.65, 0.1, 0.0, dt, pair_id);
                    pair_id += 1;
                    let row = ContactRow::build(&pb, &bodies, [Vec3::new(0.15, 0.4, 0.0), Vec3::new(-0.15, 0.4, 0.0)], 0.06, Impulse::default(), 0, None);
                    if row.bias > 0.0 {
                        eqs.pos_rows.push(eqs.rows.len() as u32);
                    }
                    eqs.rows.push(row);
                }
            }
            // Add an external constraint coupling body 0 and body 6 to test external -> contact wake.
            let mut ext = Row::point([0, 6], [Vec3::ZERO, Vec3::Y], Vec3::X, 1.0, [-10.0, 10.0]);
            ext.impulse = 0.25;
            ext.position_target = Some(2.5);
            eqs.external.push((0, ExternalEquation::new(ext, &bodies, 1.0 / 240.0)));
            (bodies, eqs)
        };

        let (mut gated_bodies, mut gated_eqs) = build_scene();
        let (mut ref_bodies, mut ref_eqs) = build_scene();

        gated_eqs.solve(&mut gated_bodies.velocity, &mut gated_bodies.correction);

        // Reference: ungated 12 velocity sweeps + 4 position sweeps.
        for (_, eq) in &ref_eqs.external { eq.apply(eq.row.impulse, &mut ref_bodies.velocity); }
        for row in &ref_eqs.rows { row.apply_warm(&mut ref_bodies.velocity); }
        for _ in 0..SWEEPS {
            for (_, eq) in &mut ref_eqs.external { eq.solve(&mut ref_bodies.velocity); }
            for row in &mut ref_eqs.rows { row.solve(&mut ref_bodies.velocity); }
        }
        for _ in 0..POSITION_SWEEPS {
            for (_, eq) in &mut ref_eqs.external { eq.solve_position(&mut ref_bodies.correction); }
            for &idx in &ref_eqs.pos_rows {
                let row = &mut ref_eqs.rows[idx as usize];
                let next = (row.correction + (row.bias - row.speed_axis(row.normal, row.n_ang_j, &ref_bodies.correction)) * row.correction_mass).max(0.0);
                row.apply_axis(row.normal, row.n_ang_r, next - row.correction, &mut ref_bodies.correction);
                row.correction = next;
            }
        }

        for i in 0..gated_bodies.pos.len() {
            assert_eq!(gated_bodies.velocity.linear[i].to_array().map(f32::to_bits), ref_bodies.velocity.linear[i].to_array().map(f32::to_bits), "linear mismatch body {i}");
            assert_eq!(gated_bodies.velocity.spin[i].to_array().map(f32::to_bits), ref_bodies.velocity.spin[i].to_array().map(f32::to_bits), "spin mismatch body {i}");
            assert_eq!(gated_bodies.correction.linear[i].to_array().map(f32::to_bits), ref_bodies.correction.linear[i].to_array().map(f32::to_bits), "corr linear mismatch body {i}");
            assert_eq!(gated_bodies.correction.spin[i].to_array().map(f32::to_bits), ref_bodies.correction.spin[i].to_array().map(f32::to_bits), "corr spin mismatch body {i}");
        }
        for (i, (g, w)) in gated_eqs.rows.iter().zip(&ref_eqs.rows).enumerate() {
            assert_eq!(g.n_impulse.to_bits(), w.n_impulse.to_bits(), "row {i} n_impulse");
            assert_eq!(g.t_impulse[0].to_bits(), w.t_impulse[0].to_bits(), "row {i} t0");
            assert_eq!(g.t_impulse[1].to_bits(), w.t_impulse[1].to_bits(), "row {i} t1");
            assert_eq!(g.correction.to_bits(), w.correction.to_bits(), "row {i} corr");
        }
    }
}
