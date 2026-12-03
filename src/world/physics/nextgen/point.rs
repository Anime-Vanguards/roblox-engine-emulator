use glam::DVec3;

use super::{Eq, Kind, Write, FIXED};
use crate::world::physics::rows::Row;

/// Studio 0.749, nextgen-mech/shelf-pivot-control and limb-socket-control. During the velocity
/// solve an offset point advances by h(v + w×r) + ½h² w×(w×r). In the free socket's first
/// coarse kick this leaves 4.4e-6 stud/s of relative point speed; rotating r exactly leaves 0.044.
pub(super) struct AngularPoint {
    lever: DVec3,
    half_turn: DVec3,
    pub(super) quadratic: DVec3,
}

impl AngularPoint {
    pub(super) fn new(lever: DVec3, spin: DVec3, dt: f64) -> Self {
        let half_turn = spin * (0.5 * dt);
        let linear = spin.cross(lever);
        let quadratic = half_turn.cross(linear);
        Self { lever, half_turn, quadratic }
    }

    /// Transpose of the point-velocity derivative with respect to spin. In the free socket
    /// this predicts the angular impulses per unit mass within 1.3e-6 on both moving ends.
    pub(super) fn angular_impulse(&self, impulse: DVec3) -> DVec3 {
        self.lever.cross(impulse) + self.lever * self.half_turn.dot(impulse)
            + impulse * self.half_turn.dot(self.lever) - self.half_turn * (2.0 * self.lever.dot(impulse))
    }
}

pub(super) struct Pivot {
    at: usize,
    levers: [DVec3; 2],
    target: [f64; 3],
}

impl Pivot {
    pub(super) fn collect(out: &mut Vec<Self>, eqs: &mut [Eq], rows: &[Row]) {
        let mut at = 0;
        while at < eqs.len() {
            let first = at;
            at += 1;
            if !std::mem::take(&mut eqs[first].curved) { continue; }
            let Some(block) = eqs.get_mut(first..first + 3) else { break };
            let Write::Row(index) = block[0].write else { continue };
            let index = index as usize;
            let head = &rows[index];
            if !head.pivot_start || head.error.is_none() { continue; }
            if !block.iter().enumerate().all(|(axis, eq)| {
                matches!(eq.write, Write::Row(i) if i as usize == index + axis)
                    && eq.kind == Kind::Bounded && eq.owner == block[0].owner && eq.block == block[0].block
                    && eq.local == block[0].local && eq.lo == f64::NEG_INFINITY && eq.hi == f64::INFINITY
                    && rows[index + axis].bodies == head.bodies && rows[index + axis].error.is_some()
                    && rows[index + axis].jacobian[1].linear == glam::Vec3::AXES[axis]
                    && rows[index + axis].jacobian[0].linear == -glam::Vec3::AXES[axis]
            }) { continue; }
            at = first + 3;
            // Jω = r×n. The three world-axis rows contain all three components of each lever.
            let levers = std::array::from_fn(|side| {
                let r = DVec3::new(block[1].j[side][5], block[2].j[side][3], block[0].j[side][4]);
                if side == 0 { -r } else { r }
            });
            if levers == [DVec3::ZERO; 2] { continue; }
            for eq in block.iter_mut() { eq.curved = true; }
            out.push(Self { at: first, levers, target: std::array::from_fn(|i| block[i].target) });
        }
    }

    pub(super) fn linearize(&self, eqs: &mut [Eq], velocities: &[[f64; 6]], dt: f64) {
        let block = &mut eqs[self.at..self.at + 3];
        let mut target = DVec3::from_array(self.target);
        for side in 0..2 {
            let local = block[0].local[side];
            if local == FIXED || self.levers[side] == DVec3::ZERO { continue; }
            let v = velocities[local as usize];
            let point = AngularPoint::new(self.levers[side], DVec3::new(v[3], v[4], v[5]), dt);
            let sign = if side == 0 { -1.0 } else { 1.0 };
            // At this iterate J(w)w includes the quadratic term twice. Move one copy to
            // the target so Jv-target still evaluates the original point velocity.
            target += sign * point.quadratic;
            for (eq, axis) in block.iter_mut().zip(DVec3::AXES) {
                eq.j[side][3..].copy_from_slice(&(sign * point.angular_impulse(axis)).to_array());
            }
        }
        for (eq, target) in block.iter_mut().zip(target.to_array()) { eq.target = target; }
    }

    /// Higher-order terms omitted by the linearized XYZ point residual on a Newton step.
    /// For trial fraction s the residual is exactly C + s Jd + s² q.
    fn step_work(&self, eqs: &[Eq], delta: &[f64], dt: f64) -> [f64; 3] {
        let block = &eqs[self.at..self.at + 3];
        let mut slope = DVec3::ZERO;
        let mut remainder = DVec3::ZERO;
        for (side, &body) in block[0].local.iter().enumerate() {
            if body == FIXED { continue; }
            let at = 6 * body as usize;
            let linear = DVec3::from_slice(&delta[at..]);
            let spin = DVec3::from_slice(&delta[at + 3..]);
            let sign = if side == 0 { -1.0 } else { 1.0 };
            slope += sign * linear;
            for axis in 0..3 {
                slope[axis] += spin.dot(DVec3::from_slice(&block[axis].j[side][3..]));
            }
            remainder += sign * spin.cross(spin.cross(self.levers[side]));
        }
        remainder *= 0.5 * dt;
        let mut work = [0.0; 3];
        for (axis, eq) in block.iter().enumerate() {
            let q = remainder[axis];
            work[0] -= eq.p * q;
            work[1] += eq.k * slope[axis] * q;
            work[2] += 0.5 * eq.k * q * q;
        }
        work
    }

    pub(super) fn limit_step(pivots: &[Self], eqs: &[Eq], rhs: &[f64], delta: &mut [f64], dt: f64) {
        if pivots.is_empty() { return; }
        let mut work = [0.0; 3];
        for pivot in pivots {
            for (sum, value) in work.iter_mut().zip(pivot.step_work(eqs, delta, dt)) { *sum += value; }
        }
        if work == [0.0; 3] { return; }
        let descent: f64 = rhs.iter().zip(delta.iter()).map(|(r, d)| r * d).sum();
        let fraction = super::linear::step_fraction(descent, work);
        if fraction == 0.0 {
            delta.fill(0.0);
        } else if fraction < 1.0 {
            for v in delta { *v *= fraction; }
        }
    }

    pub(super) fn restore(&self, eqs: &mut [Eq], rows: &[Row]) {
        for (eq, target) in eqs[self.at..self.at + 3].iter_mut().zip(self.target) {
            let Write::Row(i) = eq.write else { unreachable!() };
            for side in 0..2 {
                if eq.local[side] != FIXED {
                    let angular = rows[i as usize].jacobian[side].angular.as_dvec3();
                    eq.j[side][3..].copy_from_slice(&angular.to_array());
                }
            }
            eq.target = target;
            eq.curved = false;
        }
    }
}
