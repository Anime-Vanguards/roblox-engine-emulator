//! The same angular rows and pose update for four independent bodies.
//! Each Vec4 holds one scalar from each body. Lanes never interact.
use glam::{Mat3, Quat, Vec3, Vec4};
use super::{H, TRAPEZOID, correct, EQUALITY_SWEEPS};

type Lane = Vec4;

#[derive(Clone, Copy)]
struct Vector { x: Lane, y: Lane, z: Lane }

#[derive(Clone, Copy)]
struct Matrix { x: Vector, y: Vector, z: Vector }

impl Vector {
    #[inline]
    fn pack(v: [Vec3; 4]) -> Self {
        Self { x: Lane::from_array(v.map(|v| v.x)), y: Lane::from_array(v.map(|v| v.y)), z: Lane::from_array(v.map(|v| v.z)) }
    }

    #[inline]
    fn at(self, i: usize) -> Vec3 { Vec3::new(self.x[i], self.y[i], self.z[i]) }

    #[inline]
    fn dot(self, b: Self) -> Lane { self.x * b.x + self.y * b.y + self.z * b.z }

    #[inline]
    fn cross(self, b: Self) -> Self {
        Self { x: self.y * b.z - self.z * b.y, y: self.z * b.x - self.x * b.z, z: self.x * b.y - self.y * b.x }
    }

    #[inline]
    fn scale(self, factor: Lane) -> Self {
        Self { x: self.x * factor, y: self.y * factor, z: self.z * factor }
    }

    #[inline]
    fn add(self, b: Self) -> Self { Self { x: self.x + b.x, y: self.y + b.y, z: self.z + b.z } }

    #[inline]
    fn project(&mut self, axis: Self, error: Lane, mass: Lane, old: &mut Lane) -> bool {
        // The accumulated impulse rounds before subtraction, just as on scalar rows.
        let next = *old + error * mass;
        let delta = next - *old;
        *old = next;
        let changed = delta.cmpne(Lane::ZERO);
        if !changed.any() { return false; }
        let v = self.add(axis.scale(delta));
        self.x = Lane::select(changed, v.x, self.x);
        self.y = Lane::select(changed, v.y, self.y);
        self.z = Lane::select(changed, v.z, self.z);
        true
    }
}

impl Matrix {
    #[inline]
    fn pack(m: [Mat3; 4]) -> Self {
        Self { x: Vector::pack(m.map(|m| m.x_axis)), y: Vector::pack(m.map(|m| m.y_axis)), z: Vector::pack(m.map(|m| m.z_axis)) }
    }

    #[inline]
    fn at(self, i: usize) -> Mat3 { Mat3::from_cols(self.x.at(i), self.y.at(i), self.z.at(i)) }

    #[inline]
    fn apply(self, v: Vector) -> Vector { self.x.scale(v.x).add(self.y.scale(v.y)).add(self.z.scale(v.z)) }

    #[inline]
    fn transpose(self) -> Self {
        Self {
            x: Vector { x: self.x.x, y: self.y.x, z: self.z.x },
            y: Vector { x: self.x.y, y: self.y.y, z: self.z.y },
            z: Vector { x: self.x.z, y: self.y.z, z: self.z.z },
        }
    }

    #[inline]
    fn mul(self, rhs: Self) -> Self { Self { x: self.apply(rhs.x), y: self.apply(rhs.y), z: self.apply(rhs.z) } }

    #[inline]
    fn solve(self, mut spin: Vector, target: Vector) -> Vector {
        let mass = Vector { x: self.x.x.recip(), y: self.y.y.recip(), z: self.z.z.recip() };
        let mut impulses = [Lane::ZERO; 3];
        for _ in 0..EQUALITY_SWEEPS {
            let mut active = spin.project(self.x, target.x - spin.x, mass.x, &mut impulses[0]);
            active |= spin.project(self.z, target.z - spin.z, mass.z, &mut impulses[2]);
            active |= spin.project(self.y, target.y - spin.y, mass.y, &mut impulses[1]);
            if !active { break; }
        }
        // A zero residual needs no equality solve. Use the same f64 correction
        // as a single rig for the remaining lanes.
        if (spin.x != target.x) || (spin.y != target.y) || (spin.z != target.z) {
            spin = Vector::pack(std::array::from_fn(|i| correct(spin.at(i), self.at(i), target.at(i))));
        }
        spin
    }
}

#[derive(Clone, Copy)]
struct Rotation { x: Lane, y: Lane, z: Lane, w: Lane }

fn sqrt(v: Lane) -> Lane { Lane::from_array(v.to_array().map(f32::sqrt)) }

impl Rotation {
    fn pack(q: [Quat; 4]) -> Self {
        Self {
            x: Lane::from_array(q.map(|q| q.x)), y: Lane::from_array(q.map(|q| q.y)),
            z: Lane::from_array(q.map(|q| q.z)), w: Lane::from_array(q.map(|q| q.w)),
        }
    }

    fn at(self, i: usize) -> Quat { Quat::from_xyzw(self.x[i], self.y[i], self.z[i], self.w[i]) }

    #[inline]
    fn turn(self, omega: Vector) -> Option<Self> {
        // Preserve the two divisions and half-angle sine of Quat::from_scaled_axis.
        // Leave an exactly stationary lane to the scalar integrator (no normalization).
        let v = omega.add(Vector::pack([Vec3::ZERO; 4])).scale(Lane::splat(H));
        let magnitude = sqrt(v.dot(v));
        if magnitude.cmpeq(Lane::ZERO).any() { return None; }
        let trig = (magnitude * 0.5).to_array().map(f32::sin_cos);
        let s = Lane::from_array(trig.map(|p| p.0));
        let w = Lane::from_array(trig.map(|p| p.1));
        let x = v.x / magnitude * s;
        let y = v.y / magnitude * s;
        let z = v.z / magnitude * s;
        let q = self;
        // Match glam's SSE2 product and pairwise dot-product rounding.
        let a = (w * q.x + x * q.w) + (y * q.z - z * q.y);
        let b = (w * q.y - x * q.z) + (y * q.w + z * q.x);
        let c = (w * q.z + x * q.y) + (z * q.w - y * q.x);
        let d = (w * q.w - x * q.x) + (-y * q.y - z * q.z);
        let length = sqrt((a * a + c * c) + (b * b + d * d));
        Some(Self { x: a / length, y: b / length, z: c / length, w: d / length })
    }

    #[inline]
    fn matrix(self) -> Matrix {
        // Keep the doubling before multiplication for Mat3::from_quat rounding.
        let Self { x, y, z, w } = self;
        let (a, b, c) = (x + x, y + y, z + z);
        Matrix {
            x: Vector { x: Lane::ONE - (y * b + z * c), y: x * b + w * c, z: x * c - w * b },
            y: Vector { x: x * b - w * c, y: Lane::ONE - (x * a + z * c), z: y * c + w * a },
            z: Vector { x: x * c + w * b, y: y * c - w * a, z: Lane::ONE - (x * a + y * b) },
        }
    }
}

pub(super) struct Group {
    rotation: Rotation,
    inverse: Matrix,
    local: Matrix,
    local_inverse: Matrix,
    axes: Matrix,
}

impl Group {
    pub fn new(b: &super::Bodies, ids: [usize; 4]) -> Self {
        Self {
            rotation: Rotation::pack(ids.map(|i| b.rot[i])),
            inverse: Matrix::pack(ids.map(|i| b.inv_inertia[i])),
            local: Matrix::pack(ids.map(|i| b.local_inertia(i))),
            local_inverse: Matrix::pack(ids.map(|i| b.local_inverse(i))),
            axes: Matrix::pack(ids.map(|i| b.rot_mat[i])),
        }
    }

    pub fn advance(&mut self, start: [Vec3; 4], goals: [Vec3; 4]) -> Option<[(Quat, Mat3, Vec3); 4]> {
        let spin = self.inverse.solve(Vector::pack(start), Vector::pack(goals));
        let momentum = self.axes.apply(self.local.apply(self.axes.transpose().apply(spin)));
        let bend = self.inverse.apply(spin.cross(momentum)).scale(Lane::splat(0.5 * H * H));
        if bend.dot(bend).cmpgt(Lane::splat(TRAPEZOID)).any() { return None; }
        self.rotation = self.rotation.turn(spin)?;
        self.axes = self.rotation.matrix();
        self.inverse = self.axes.mul(self.local_inverse).mul(self.axes.transpose());
        let next = self.inverse.apply(momentum);
        Some(std::array::from_fn(|i| (self.rotation.at(i), self.axes.at(i), next.at(i))))
    }
}
