//! Aerodynamics: Workspace.FluidForces = Experimental, BasePart.EnableFluidForces, Workspace.AirDensity and GlobalWind.
//!
//! Measured in Studio 0.749 (NextGen) with FluidForceSensor:EvaluateAsync sweeps and stepped truth scenes
//! (results/AERO-O.md, spec/aerodynamics.md):
//! - Each face of a box takes a force along its inward normal at sample points: f = ρ·|u|²·w·C(s), with u the
//!   point's velocity through the air, s = u·n/|u|, only where u·n > 0. A *plate* (smallest dimension at most 0.2 of
//!   the middle one) uses a measured lift curve C(s); any other box C(s) = s. Dimensions below 0.05 count as 0.05.
//! - Each face is split along one diagonal, fixed per face (+x, -x, +y, -y, +z, -z take split 0, 1, 0, 1, 1, 0). Faces
//!   normal to the part's unique smallest dimension sample Strang's 3-point rule on both triangles, every other face
//!   the triangle centroids.
//! - Studio averages two passes: this mesh at the body's spin, and the mesh with every diagonal swapped at the
//!   opposite spin (its torque negated). So the force is even and the torque odd in the spin, except for the small
//!   chiral part the single diagonals leave (a torque about the flow axis from partly windward faces).
//! - A ball takes an isotropic drag K·ρ·d²·|v|·v plus a spin term, fitted (its mesh is not known yet).
//! - Air density falls with height: AirDensity·exp(-y·ln 20/100000) above 0. Every fluid-forced part has buoyancy -ρ·V·g.
//! - The force is implicit: each solver step uses the velocity at the step's end.

use glam::{Mat3, Vec3};

/// Lift curve knots C(s) at s = 0, 0.1, ..., 1 and the cubic spline's second derivatives (natural at 0, slope 1.303867 at 1).
const PLATE_C: [f32; 11] = [0.0, 0.31065866, 0.6118092, 0.8704122, 0.8296747, 0.74952245, 0.72050756, 0.7369189, 0.79280335, 0.8822043, 1.0];
const PLATE_M: [f32; 11] = [0.0, -2.9948394, 6.274499, -47.631718, 4.6481566, 5.3901787, 4.4735627, 3.9713147, 3.3250332, 2.8384411, 2.3580763];
/// Ball drag: F = -ρ·(BALL_DRAG·d²·|v| + BALL_SPIN_DRAG·d³·|ω|)·v; spin-down T = -ρ·(BALL_SPIN·d⁵·|ω| + BALL_SPIN_FLOW·d⁴·|v|)·ω.
const BALL_DRAG: f32 = 0.515135;
const BALL_SPIN_DRAG: f32 = 0.20754;
const BALL_SPIN: f32 = 2.48257e-4;
const BALL_SPIN_FLOW: f32 = 5.6045e-4;
const MIN_SIZE: f32 = 0.05;

fn plate_c(s: f32) -> f32 {
    let s = s.clamp(0.0, 1.0);
    let k = ((s * 10.0) as usize).min(9);
    let (a, c) = ((k as f32 + 1.0) * 0.1 - s, s - k as f32 * 0.1);
    let (a, c) = (a * 10.0, c * 10.0);
    a * PLATE_C[k] + c * PLATE_C[k + 1] + ((a * a * a - a) * PLATE_M[k] + (c * c * c - c) * PLATE_M[k + 1]) * (0.01 / 6.0)
}

#[derive(Clone, Copy, Debug)]
struct Sample { p: Vec3, n: Vec3, w: f32, plate: bool }

#[derive(Clone, Copy, Debug)]
struct Ball { centre: Vec3, d: f32 }

/// One box part: its centre (body frame) and its face samples relative to that centre, for both passes.
#[derive(Clone, Debug, Default)]
struct Faces { centre: Vec3, samples: Vec<Sample>, mirror: Vec<Sample> }

/// A body's aerodynamic surface in its own frame (relative to its centre of mass, as installed).
#[derive(Clone, Debug, Default)]
pub struct AeroBody {
    parts: Vec<Faces>,
    balls: Vec<Ball>,
    /// Buoyancy: total displaced volume and its first moment about the centre of mass.
    volume: f32,
    moment: Vec3,
}

/// Air for one frame: density at height 0 and the wind.
#[derive(Clone, Copy, Debug)]
pub struct Air { pub density: f32, pub wind: Vec3 }

impl Air {
    pub fn density_at(&self, y: f32) -> f32 {
        if y > 0.0 { self.density * (-y * (20.0f32.ln() / 100000.0)).exp() } else { self.density }
    }

    /// GlobalWind at height `y` (the body's centre of mass). Studio scales the horizontal part by
    /// ((y + 7.68e-5)/5)^(ln 3/ln 200): 1x at y = 5, 3x from y = 1000 up, nothing below y = -7.68e-5. The vertical part is
    /// never scaled. (Stepped probes s16-s18, 1e-6.)
    pub fn wind_at(&self, y: f32) -> Vec3 {
        const OFFSET: f32 = 7.68e-5;
        let scale = ((y + OFFSET).max(0.0) / 5.0).powf(3.0f32.ln() / 200.0f32.ln()).min(3.0);
        Vec3::new(self.wind.x * scale, self.wind.y, self.wind.z * scale)
    }
}

/// Barycentric rules on a triangle: one centroid point, or Strang's three interior points.
const CENTROID: [[f32; 3]; 1] = [[1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0]];
const STRANG: [[f32; 3]; 3] = [[2.0 / 3.0, 1.0 / 6.0, 1.0 / 6.0], [1.0 / 6.0, 2.0 / 3.0, 1.0 / 6.0], [1.0 / 6.0, 1.0 / 6.0, 2.0 / 3.0]];
/// Diagonal split per face (+x, -x, +y, -y, +z, -z) of the first pass: 0 cuts corner (-,-) to (+,+) of the face's
/// (k+1, k+2) axes, 1 the other diagonal (s19/s20: the torque about the flow axis from partly windward faces).
const SPLITS: [usize; 6] = [0, 1, 0, 1, 1, 0];

impl AeroBody {
    pub fn is_empty(&self) -> bool { self.parts.is_empty() && self.balls.is_empty() && self.volume == 0.0 }

    /// Add a box part at `pos`/`rot` (body frame) with half extents `half`.
    pub fn add_box(&mut self, pos: Vec3, rot: Mat3, half: Vec3, forces: bool, volume_scale: f32) {
        let size = (half * 2.0).max(Vec3::splat(MIN_SIZE));
        let h = size * 0.5;
        // (plate-glide PlateOff: a part with EnableFluidForces off falls at exactly 196.2, no buoyancy either)
        if !forces { return; }
        self.add_volume(pos, size.x * size.y * size.z * volume_scale);
        let dims = size.to_array();
        let mut sorted = dims;
        sorted.sort_by(f32::total_cmp);
        let plate = sorted[0] <= 0.2 * sorted[1];
        let least = sorted[0];
        let unique = dims.iter().filter(|&&d| d == least).count() == 1;
        let corners = [[-1.0f32, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]];
        let triangles = [[[0, 1, 2], [0, 2, 3]], [[1, 2, 3], [1, 3, 0]]];
        let mut part = Faces { centre: pos, ..Faces::default() };
        for k in 0..3 {
            let (i, j) = ((k + 1) % 3, (k + 2) % 3);
            let rule: &[[f32; 3]] = if unique && dims[k] == least { &STRANG } else { &CENTROID };
            let area = size[i] * size[j];
            let w = area / (2.0 * rule.len() as f32);
            for (face, sign) in [(2 * k, 1.0f32), (2 * k + 1, -1.0)] {
                let mut n = Vec3::ZERO;
                n[k] = sign;
                for (pass, split) in [SPLITS[face], 1 - SPLITS[face]].into_iter().enumerate() {
                    for tri in triangles[split] {
                        for bary in rule {
                            let mut local = Vec3::ZERO;
                            local[k] = sign * h[k];
                            local[i] = tri.iter().zip(bary).map(|(&c, &l)| l * corners[c][0]).sum::<f32>() * h[i];
                            local[j] = tri.iter().zip(bary).map(|(&c, &l)| l * corners[c][1]).sum::<f32>() * h[j];
                            let sample = Sample { p: rot * local, n: rot * n, w, plate };
                            if pass == 0 { part.samples.push(sample) } else { part.mirror.push(sample) }
                        }
                    }
                }
            }
        }
        self.parts.push(part);
    }

    pub fn add_ball(&mut self, pos: Vec3, diameter: f32, forces: bool) {
        let d = diameter.max(MIN_SIZE);
        if !forces { return; }
        self.add_volume(pos, std::f32::consts::PI / 6.0 * d * d * d);
        self.balls.push(Ball { centre: pos, d });
    }

    fn add_volume(&mut self, pos: Vec3, volume: f32) {
        self.volume += volume;
        self.moment += pos * volume;
    }

    /// Force and torque (about the centre of mass) in the world frame, for a body turned by `rot` from its installed
    /// frame, moving at `v` and spinning at `w` (world), in air `air` with density `rho` here.
    pub fn evaluate(&self, rot: Mat3, v: Vec3, w: Vec3, wind: Vec3, rho: f32) -> (Vec3, Vec3) {
        let back = rot.transpose();
        let v = back * (v - wind);
        let w = back * w;
        let (mut force, mut torque) = (Vec3::ZERO, Vec3::ZERO);
        for part in &self.parts {
            // Each part as EvaluateAsync sees it: its own velocity, the two passes about its own centre.
            let at = v + w.cross(part.centre);
            let (first, first_torque) = faces(&part.samples, at, w, rho);
            let (second, second_torque) = faces(&part.mirror, at, -w, rho);
            let f = (first + second) * 0.5;
            force += f;
            torque += (first_torque - second_torque) * 0.5 + part.centre.cross(f);
        }
        for ball in &self.balls {
            let u = v + w.cross(ball.centre);
            let (d, spin) = (ball.d, w.length());
            let f = u * -(rho * (BALL_DRAG * d * d * u.length() + BALL_SPIN_DRAG * d * d * d * spin));
            force += f;
            torque += ball.centre.cross(f) + w * -(rho * (BALL_SPIN * d.powi(5) * spin + BALL_SPIN_FLOW * d.powi(4) * u.length()));
        }
        (rot * force, rot * torque)
    }

    /// Buoyancy force and torque (world) under gravity `g` for a body turned by `rot`.
    pub fn buoyancy(&self, rot: Mat3, g: Vec3, rho: f32) -> (Vec3, Vec3) {
        if self.volume == 0.0 { return (Vec3::ZERO, Vec3::ZERO); }
        let force = g * -(rho * self.volume);
        let arm = rot * (self.moment / self.volume);
        (force, arm.cross(force))
    }
}

/// Force and torque of one pass over the face samples (body frame).
fn faces(samples: &[Sample], v: Vec3, w: Vec3, rho: f32) -> (Vec3, Vec3) {
    let (mut force, mut torque) = (Vec3::ZERO, Vec3::ZERO);
    for s in samples {
        let u = v + w.cross(s.p);
        let un = u.dot(s.n);
        if un <= 0.0 { continue; }
        let u2 = u.length_squared();
        let speed = u2.sqrt();
        let c = if s.plate { plate_c(un / speed) } else { (un / speed).min(1.0) };
        let f = s.n * (-(rho * u2 * s.w * c));
        force += f;
        torque += s.p.cross(f);
    }
    (force, torque)
}

/// What one free-flight step needs to add the aerodynamic force.
#[derive(Clone, Copy)]
pub struct Flight<'a> {
    pub body: &'a AeroBody,
    pub air: Air,
    /// World rotation and centre of mass of the body when the flight started.
    pub start_rot: Mat3,
    pub start_centre: Vec3,
    pub mass: f32,
}

pub fn enabled() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var("REE_AERO").as_deref() != Ok("0"))
}

/// A fluid-forced NextGen body with unequal inertia turns by the implicit trapezoid at its world momentum (gravity.rs);
/// REE_AERO_TRAPEZOID=0 carries its angular velocity instead, as before.
pub fn trapezoid_enabled() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var("REE_AERO_TRAPEZOID").as_deref() != Ok("0"))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn plate_curve_hits_its_knots() {
        for (k, &c) in PLATE_C.iter().enumerate() {
            assert!((plate_c(k as f32 * 0.1) - c).abs() < 2e-6, "knot {k}");
        }
    }

    #[test]
    fn face_on_plate_and_cube_drag() {
        // Studio: a 4x0.2x4 plate face-on at 10 stud/s takes ρ·v²·16; a 4-stud cube at any heading ρ·|v|·16·v.
        let mut plate = AeroBody::default();
        plate.add_box(Vec3::ZERO, Mat3::IDENTITY, Vec3::new(2.0, 0.1, 2.0), true, 1.0);
        let (f, _) = plate.evaluate(Mat3::IDENTITY, Vec3::new(0.0, -10.0, 0.0), Vec3::ZERO, Vec3::ZERO, 0.0012);
        assert!((f.y - 0.0012 * 100.0 * 16.0).abs() < 1e-5, "{f}");
        let mut cube = AeroBody::default();
        cube.add_box(Vec3::ZERO, Mat3::IDENTITY, Vec3::splat(2.0), true, 1.0);
        let v = Vec3::new(3.0, -4.0, 5.0);
        let (f, _) = cube.evaluate(Mat3::IDENTITY, v, Vec3::ZERO, Vec3::ZERO, 0.0012);
        let expect = v * -(0.0012 * v.length() * 16.0);
        assert!((f - expect).length() < 1e-4, "{f} {expect}");
    }

    #[test]
    fn partly_windward_faces_match_studio() {
        // Studio 0.749 (s19 c4-v30-wy5, in density units): a 4-stud cube at (30, 0, 0) spinning (0, 5, 0) feels
        // F (-15355.9, 0, 0) and T (353.2, -3209.9, 0): no side force, a torque about the flow axis.
        let mut cube = AeroBody::default();
        cube.add_box(Vec3::ZERO, Mat3::IDENTITY, Vec3::splat(2.0), true, 1.0);
        let (f, t) = cube.evaluate(Mat3::IDENTITY, Vec3::new(30.0, 0.0, 0.0), Vec3::new(0.0, 5.0, 0.0), Vec3::ZERO, 1.0);
        assert!((f - Vec3::new(-15355.9, 0.0, 0.0)).length() < 0.5, "{f}");
        assert!((t - Vec3::new(353.2, -3209.9, 0.0)).length() < 1.0, "{t}");
        // With the flow oblique (s20 c4-va-wy): F (-16027.4, 0, -5174.4), T (298.6, -3409.4, 17.9).
        let (f, t) = cube.evaluate(Mat3::IDENTITY, Vec3::new(30.0, 0.0, 10.0), Vec3::new(0.0, 5.0, 0.0), Vec3::ZERO, 1.0);
        assert!((f - Vec3::new(-16027.4, 0.0, -5174.4)).length() < 1.0, "{f}");
        assert!((t - Vec3::new(298.6, -3409.4, 17.9)).length() < 1.0, "{t}");
    }

    #[test]
    fn wind_grows_with_height() {
        // Studio 0.749, GlobalWind (0, 0, 20): a resting cube sees 2.0087 at y = 0, 20 at y = 5, 37.2221 at y = 100,
        // 60 from y = 1000 up and nothing at y = -0.001; GlobalWind (0, 20, 0) is 20 at every height.
        let air = Air { density: 0.0012, wind: Vec3::new(0.0, 0.0, 20.0) };
        for (y, z) in [(0.0, 2.0087), (5.0, 20.0), (100.0, 37.2221), (1000.0, 60.0), (5000.0, 60.0), (-0.001, 0.0)] {
            assert!((air.wind_at(y).z - z).abs() < 2e-4, "y {y}: {}", air.wind_at(y));
        }
        let up = Air { density: 0.0012, wind: Vec3::new(0.0, 20.0, 0.0) };
        assert_eq!(up.wind_at(-10.0), up.wind);
        assert_eq!(up.wind_at(1000.0), up.wind);
    }

    #[test]
    fn spinning_cube_matches_studio() {
        // Studio 0.749: a 4-stud cube spun at 10 rad/s about y reads T_y = -29.983079·ρ·100 (s12 w1-k10 / w4).
        let mut cube = AeroBody::default();
        cube.add_box(Vec3::ZERO, Mat3::IDENTITY, Vec3::splat(2.0), true, 1.0);
        let (_, t) = cube.evaluate(Mat3::IDENTITY, Vec3::ZERO, Vec3::new(0.0, 10.0, 0.0), Vec3::ZERO, 0.0012);
        assert!((t.y / (0.0012 * 100.0) + 29.98308).abs() < 1e-3, "{t}");
    }

    #[test]
    fn a_tumbling_rod_stays_on_its_spin_axis() {
        // fluid-forces/rod-spin: a 0.4x12x0.4 rod of density 0.1 thrown at 20 studs/s along x, spinning 10 rad/s about z,
        // stepped at 240 Hz. Carrying world momentum with an explicit turn blew its tiny long-axis inertia up to 850 rad/s
        // by frame 9. With the implicit trapezoid its out-of-plane spin follows Studio's: frame 12 reads
        // (-0.2225, -0.0898) rad/s about x and y, and the rod stays in its plane (vz 1e-4).
        use crate::world::gravity::{Body, FlightDrift, FlightRules, Input, SinglePartFlight, flight_steps};
        let size = Vec3::new(0.4, 12.0, 0.4);
        let mass = 0.1 * size.x * size.y * size.z;
        let inertia = Mat3::from_diagonal(Vec3::new(size.y * size.y + size.z * size.z, size.x * size.x + size.z * size.z,
            size.x * size.x + size.y * size.y) * (mass / 12.0));
        let mut rod = AeroBody::default();
        rod.add_box(Vec3::ZERO, Mat3::IDENTITY, size * 0.5, true, 1.0);
        let air = Air { density: 0.0012, wind: Vec3::ZERO };
        let (mut centre, mut rot) = (Vec3::new(0.0, 100.0, 0.0), Mat3::IDENTITY);
        let (mut linear, mut spin) = (Vec3::new(20.0, 0.0, 0.0), Vec3::new(0.0, 0.0, 10.0));
        for _ in 0..12 {
            let flight = Flight { body: &rod, air, start_rot: rot, start_centre: centre, mass };
            let body = Body { mass, centre, inertia: rot * inertia * rot.transpose() };
            let single = SinglePartFlight { centre, mass, isotropic: false, centred: true, frame: Some((rot, inertia)) };
            let mut ticks = std::iter::repeat_n(1.0f32 / 240.0, 4);
            let (motion, _, _) = flight_steps::<true>(Input { linear, spin, ..Input::default() }, Some(body), (|_, _| Vec3::new(0.0, -196.2, 0.0), |_, _, _| None),
                Some(single), &mut FlightDrift::default(), FlightRules { next_generation: true, aero: Some(flight) }, |_, _| ticks.next().map(|dt| (dt, 0.0)));
            centre += motion.moved;
            rot = motion.rotation.map(|(r, _)| r).unwrap_or(Mat3::from_quat(motion.turn) * rot);
            (linear, spin) = (motion.linear, motion.omega);
        }
        assert!((spin.truncate() - glam::Vec2::new(-0.2225, -0.0898)).length() < 0.02, "{spin}");
        assert!(linear.z.abs() < 1e-3, "{linear}");
    }
}
