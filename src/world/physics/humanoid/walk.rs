//! Independent Running rigs on stationary horizontal box faces. Stage one frame,
//! checking the full sensor and collision sweeps before changing any body. The
//! ordinary solver owns interacting bodies. After gathering contacts it can
//! still hand independent motor blocks to the same impulse routines.
mod angular;
pub(in crate::world::physics) mod tick;
pub(in crate::world::physics) mod slice;

use glam::{Mat3, Quat, Vec3};
use crate::{State, value::Value};
use super::{Controllers, Feedback, RUNNING, Rig, climb, floor, motion};
use crate::world::physics::{self as physics, Frame, Physics, FlightShape, body::{Bodies, BodyId, FloorGeometry}, broad::Bounds, collide::{Pose, Shape}, solver};

use physics::{FINE_DT as H, body::TRAPEZOID};
use motion::{REST_SPEED, SUPPORT_SLOP};

// solver::sweep_scalar_packed skips bilateral rows on the final sweep.
// Their last update is the direct solve, even if they have not converged.
const EQUALITY_SWEEPS: usize = solver::SWEEPS - 1;

#[derive(Default)]
pub(super) struct Batch {
    pub(super) enabled: bool,
    packed: bool,
    per_slice: bool,
    loose: bool,
    pub(super) check: bool,
    pending: bool,
    ticks: tick::Ticks,
    pub(super) slices: slice::Slices,
    pub(super) direct_ticks: usize,
    pub(super) full_ticks: usize,
    rig_ticks: usize,
    stats: Option<Coverage>,
    results: Vec<Runner>,
    regions: Vec<Bounds>,
    stepping: Vec<bool>,
    #[cfg(test)]
    pub frames: usize,
    #[cfg(test)]
    pub(super) reads: Option<(crate::InstanceId, crate::NameId, Vec<glam::Affine3A>)>,
}

// The two frame counts can overlap when a coarse drive takes the first
// slice. The two tick counts are disjoint. Both denominators include idle rigs.
#[derive(Default)]
struct Coverage {
    frames: usize,
    whole: usize,
    tails: usize,
    direct: usize,
    seen: Vec<bool>,
}

impl Batch {
    pub fn new() -> Self {
        let mode = crate::env_track::var(crate::env_track::Key::R_ENGINE_HUMANOID_WALK);
        Self {
            enabled: mode.as_deref() != Some("0"),
            check: !cfg!(test) && mode.as_deref() == Some("check"),
            stats: (mode.as_deref() == Some("stats")).then(Coverage::default),
            loose: crate::env_track::var(crate::env_track::Key::R_ENGINE_WALK_LOOSE).as_deref() != Some("0"),
            per_slice: crate::env_track::var(crate::env_track::Key::R_ENGINE_WALK_SLICES).as_deref() != Some("0"),
            packed: cfg!(target_arch = "x86_64") && crate::env_track::var(crate::env_track::Key::R_ENGINE_WALK_LANES).as_deref() != Some("0"),
            ..Self::default()
        }
    }
}

struct Walk {
    body: BodyId,
    floor: BodyId,
    pose: Pose,
    rot: Quat,
    linear: Vec3,
    spin: Vec3,
    turning: motion::Turning,
    feedback: Feedback,
    relative: Vec3,
    support: f32,
    offset: Vec3,
}

// The impulses on the three linear axes are independent on an anchored floor.
// Still accumulate each impulse before subtracting the old one: the solver rounds
// twice, so directly applying the velocity error changes the settling tail.
#[inline]
fn axis(mut speed: f32, target: f32, inverse: f32, cap: f32) -> f32 {
    let mass = inverse.recip();
    let mut old = 0.0;
    let sweeps = if cap.is_infinite() { EQUALITY_SWEEPS } else { solver::SWEEPS };
    for _ in 0..sweeps {
        let next = (old + (target - speed) * mass).clamp(-cap, cap);
        if next == old { break; }
        speed += inverse * (next - old);
        old = next;
    }
    speed
}

// ldl::Factor::numeric regularizes an equality by one float32 epsilon.
// Retain the f64 factorization and f32 application to round like Factor::solve.
#[inline]
fn pivot(value: f32) -> f64 {
    let d = f64::from(value);
    d + d * f64::from(f32::EPSILON)
}

#[inline]
fn suspension(speed: f32, goal: f32, inverse: f32) -> f32 {
    let projected = axis(speed, goal, inverse, f32::INFINITY);
    let delta = (f64::from(goal) - f64::from(projected)) * pivot(inverse).recip();
    projected + inverse * delta as f32
}

// ExternalEquation::apply_response_packed adds the support row's zero
// angular response before the first motor sweep. A positive impulse thus
// clears -0. Later additions cannot turn +0 back into -0. If that first
// impulse cannot settle the sign, leave the interleaved rows to the solver.
#[inline]
fn supported_spin(spin: Vec3, speed: f32, goal: f32, inverse: f32) -> Option<Vec3> {
    if !spin.to_array().map(f32::to_bits).contains(&(-0.0f32).to_bits()) { return Some(spin); }
    let impulse = (goal - speed) * inverse.recip();
    (impulse.is_finite() && impulse > 0.0).then_some(spin + Vec3::ZERO)
}

// The angular rows form a dense 3×3 block in X, Z, yaw order. The support
// equality is independent. Use the same lower triangle as ldl::coupling:
// the other triangle can differ by one ulp in the rotated inertia tensor.
#[inline]
fn correct(spin: Vec3, a: Mat3, target: Vec3) -> Vec3 {
    if spin == target { return spin; }
    let x = a.x_axis;
    let z = a.z_axis;
    let y = a.y_axis;
    let dx = pivot(x.x);
    let ix = dx.recip();
    let zx = f64::from(x.z) * ix;
    let yx = f64::from(x.y) * ix;
    let dz = pivot(z.z) - zx * (zx * dx);
    let iz = dz.recip();
    let yz = (f64::from(z.y) - yx * (zx * dx)) * iz;
    let dy = pivot(y.y) - yx * (yx * dx) - yz * (yz * dz);
    let iy = dy.recip();
    let rx = f64::from(target.x) - f64::from(spin.x);
    let rz = f64::from(target.z) - f64::from(spin.z) - rx * zx;
    let ry = f64::from(target.y) - f64::from(spin.y) - rx * yx - rz * yz;
    let cy = ry * iy;
    let cz = rz * iz - cy * yz;
    let cx = rx * ix - cz * zx - cy * yx;
    let mut result = spin;
    // Factor::solve applies the rounded corrections in reverse elimination order.
    if cy as f32 != 0.0 { result += y * cy as f32; }
    if cz as f32 != 0.0 { result += z * cz as f32; }
    if cx as f32 != 0.0 { result += x * cx as f32; }
    result
}

// The same projected Gauss-Seidel sweeps as solver::step, in motor row order.
// Each angular impulse changes all three axes. Keep the accumulated impulse
// subtraction for exactly the same rounding as the general rows.
#[inline]
fn torque(mut spin: Vec3, inverse: Mat3, target: Vec3) -> Vec3 {
    let mut impulse = Vec3::ZERO;
    let mass = Vec3::new(inverse.x_axis.x, inverse.y_axis.y, inverse.z_axis.z).recip();
    for _ in 0..EQUALITY_SWEEPS {
        let old = impulse;
        impulse.x += (target.x - spin.x) * mass.x;
        if impulse.x != old.x { spin += inverse.x_axis * (impulse.x - old.x); }
        impulse.z += (target.z - spin.z) * mass.z;
        if impulse.z != old.z { spin += inverse.z_axis * (impulse.z - old.z); }
        impulse.y += (target.y - spin.y) * mass.y;
        if impulse.y != old.y { spin += inverse.y_axis * (impulse.y - old.y); }
        if old == impulse { break; }
    }
    correct(spin, inverse, target)
}

#[test]
fn walking_batch_corrects_a_turn_on_the_last_sweep() {
    use crate::{InstanceId, world::gravity::Body};
    use physics::{Contacts, Islands, Solver, Substep};

    // Coupled principal axes keep a residual through the last projected
    // sweep, as in the shallow-turn-onset and R15 corner probes.
    let world = InstanceId { index: 0, generation: 1 };
    let part = InstanceId { index: 1, generation: 1 };
    let mut b = Bodies::default();
    let inertia = Mat3::from_cols(Vec3::new(4.0, 0.4, 2.5), Vec3::new(0.4, 2.0, 0.6), Vec3::new(2.5, 0.6, 3.0));
    b.add(world, &[part], Body { mass: 12.0, centre: Vec3::ZERO, inertia }, false);
    b.meta[0].prepared = true;
    let mut solver = Solver::default();
    let mut islands = Islands::default();
    for index in 0..32 {
        let start = Vec3::new(0.1, -0.15, 0.025) * (index + 1) as f32;
        let goal = Vec3::new(1.0e-7, 0.6, -2.0e-6);
        b.velocity.spin[0] = start;
        let mut rows = [Vec3::X, Vec3::Z, Vec3::Y].map(|axis| {
            let mut row = super::single_angular(0, axis, goal.dot(axis));
            row.mechanism = Some(part);
            row
        });
        islands.begin(b.pos.len(), &b.awake);
        solver.step(&mut b, &mut Contacts::default(), &mut islands, &mut rows, &[], Substep { index, dt: H, gravity: Vec3::ZERO });
        let result = torque(start, b.inv_inertia[0], goal);
        assert_eq!(b.velocity.spin[0].to_array().map(f32::to_bits), result.to_array().map(f32::to_bits), "turn {index}");
    }
}

struct Step<'a> {
    state: &'a State,
    b: &'a Bodies,
    frame: Frame<'a>,
    decay: [f32; 2],
}

struct Runner {
    index: usize,
    motion: Walk,
    drive: super::Drive,
    root: Pose,
    hull: Bounds,
    origin: Vec3,
    half: Vec3,
    platform: usize,
    reach: f32,
    radius: f32,
    heading: Vec3,
    desired: Vec3,
    acceleration: f32,
    region: Bounds,
}

impl Runner {
    #[inline]
    fn support(&self, p: Vec3) -> Option<(Vec3, f32)> {
        let local = p - self.origin;
        if local.x.abs() + self.radius >= self.half.x || local.z.abs() + self.radius >= self.half.z { return None; }
        // Keep both subtractions from Footprint::sense. Substituting the
        // box top directly changes float32 rounding on high floors.
        let depth = local.y - self.half.y;
        let minimum = floor::Footprint::min_depth(self.drive.size.y * 0.5);
        if !floor::Footprint::within_box(depth, minimum, self.reach) || p.y - self.reach > self.origin.y + self.half.y {
            return None;
        }
        let point = p - Vec3::Y * depth;
        let lift = point.y + self.drive.clearance - p.y;
        let speed = self.motion.linear.y;
        let retained = speed <= REST_SPEED || speed <= self.motion.support + REST_SPEED;
        (retained && lift >= -SUPPORT_SLOP && p.y - point.y <= self.drive.material_reach(true)).then_some((point, lift))
    }
}

fn supported(r: &Rig) -> bool {
    let d = r.drive;
    let running = d.state == RUNNING && d.rotates && d.can_support && r.in_range && r.feedback.sampled;
    let transition = r.onset || r.launch_pending || r.lowering.is_some() || r.jumped_from_climb
        || r.feedback.seat.is_some() || r.pair_speed.is_some() || r.saw_air;
    running && !transition && r.floor_velocity == Vec3::ZERO
        && d.clearance > d.size.y * 0.5 && d.size.cmpgt(Vec3::ZERO).all()
}

fn eligible_body(b: &Bodies, i: BodyId, r: &Rig) -> bool {
    let m = &b.meta[i];
    let mass = b.inv_mass[i].recip();
    let bound = m.prepared && m.valid && !m.first && !m.held && !m.recheck && r.binding.body == Some(i);
    let joined = m.visual_parts == 0 && m.parts.len() > 1 && m.board.is_none();
    bound && joined && !m.invalid_rotation && mass.is_finite() && mass > 0.0
}

impl Step<'_> {
    fn platform(&self, r: &Rig, i: BodyId) -> Option<(BodyId, usize, Vec3)> {
        let b = self.b;
        let (part, floor, index) = b.slot(r.floor_part?)?;
        let shapes = b.part_shapes[index].clone();
        if shapes.len() != 1 || !b.meta[floor].anchored || b.meta[floor].world != b.meta[i].world { return None; }
        if b.velocity.linear[floor] != Vec3::ZERO || b.velocity.spin[floor] != Vec3::ZERO { return None; }
        let material = self.state.dom.raw_get(part, r.sensor.material_name).and_then(Value::as_enum);
        if r.sensed_floor != Some(part) || material != r.floor { return None; }
        let piece = &b.shapes[shapes.start];
        let Shape::Box { half } = &piece.shape else { return None };
        if piece.pose.rot != Mat3::IDENTITY || !piece.collidable || !r.sensor.allows(piece)
            || !matches!(piece.floor_geometry, FloorGeometry::Collider) { return None; }
        Some((floor, shapes.start, *half))
    }

    fn prepare(&self, index_in_rigs: usize, r: &Rig) -> Option<Runner> {
        let d = r.drive;
        if !supported(r) { return None; }
        let b = self.b;
        let (_, i, part) = b.slot(d.root)?;
        if !eligible_body(b, i, r) { return None; }
        let mass = b.inv_mass[i].recip();
        let desired = motion::walk_velocity(d.walk, d.speed, Vec3::Y, d.slope_cos);
        let heading = desired.normalize_or_zero();
        if heading == Vec3::ZERO { return None; }
        let root = b.part_pose[part];
        let hull = Bounds::walker_hull(b, i)?;
        let (floor, platform, half) = self.platform(r, i)?;
        let piece = &b.shapes[platform];
        let origin = piece.pose.pos;
        let half_size = d.size * 0.5;
        let reach = d.material_reach(true).max(d.clearance);
        // Sum of horizontal half-extents bounds every yaw. Include the five
        // walk rays (1.6 half-depths) and the ladder probe from Rig::observe.
        let radius = floor::Footprint::radius(half_size).max(climb::reach(d.is_r15, true));
        let acceleration = motion::traction(floor::walking_friction(piece.material), mass);
        if !acceleration.is_finite() || acceleration < 0.0 { return None; }
        let w = Walk { body: i, floor, pose: Pose { pos: b.pos[i], rot: b.rot_mat[i] }, rot: b.rot[i],
            linear: b.velocity.linear[i], spin: b.velocity.spin[i], turning: r.turning, feedback: r.feedback,
            relative: r.relative, support: r.support_speed?, offset: r.floor_offset };
        let region = Bounds { lo: Vec3::splat(f32::INFINITY), hi: Vec3::splat(f32::NEG_INFINITY) };
        Some(Runner { index: index_in_rigs, motion: w, drive: d, root, hull, origin, half, platform,
            reach, radius, heading, desired, acceleration, region })
    }

    // Both scalar and packed rotations take their targets here. Support, traction,
    // floor coverage and collision checks are identical for every group size.
    #[inline]
    fn targets<const SINGLE: bool>(&self, runner: &mut Runner, slice: usize) -> Option<Vec3> {
        let Runner { drive: d, root, origin, half, reach, radius, heading, desired, acceleration, .. } = *runner;
        let w = &runner.motion;
        let (i, floor) = (w.body, w.floor);
        let b = self.b;
        let m = &b.meta[i];
        let inv = b.inv_mass[i];
        let mass = inv.recip();
        let top = origin.y + half.y;
        let half_size = d.size * 0.5;
        let count = self.frame.schedule.count;
        let frame = self.state.sched.frame;
        let pose = if root.rot == Mat3::IDENTITY { Pose { pos: w.pose.pos + w.pose.rot * root.pos, rot: w.pose.rot } } else { w.pose.compose(root) };
        let p = pose.pos;
        let (point, lift) = runner.support(p)?;
        let w = &mut runner.motion;
        let v = w.linear;
        let dt = if slice == 0 { self.frame.dt } else { (count - slice) as f32 * H };
        let (moved, spin) = if slice == 0 { (m.predicted.moved, m.predicted.omega) }
            else { ((v + self.frame.gravity * dt) * dt, w.spin) };
        let sweep = runner.hull.walker(m.radius, w.pose, moved, spin, dt)?;
        if sweep.lo.y <= top { return None; }
        runner.region = runner.region.join(Bounds { lo: p - Vec3::new(radius, reach, radius), hi: p + Vec3::new(radius, half_size.y, radius) }).join(sweep);
        if SINGLE || slice + 1 == count {
            w.feedback.sampled = true;
            w.feedback.ground = true;
            w.feedback.airborne = 0.0;
            w.feedback.ladder = false;
            w.feedback.upright = pose.rot.y_axis.y;
            w.feedback.speed = v.length();
            w.feedback.spin = w.spin.length();
            w.relative = v;
            w.offset = point - b.pos[floor];
        }
        w.support = motion::support_speed(lift, v.y, H);
        let planar = v.with_y(0.0);
        let target = if planar == desired { planar } else { motion::drive_speed(planar, desired, acceleration, H) };
        w.linear += self.frame.gravity * H;
        let vertical = w.linear.y;
        w.linear.y = suspension(vertical, w.support, inv);
        if target != planar {
            let cap = mass * acceleration * H;
            w.linear.x = axis(v.x, target.x, inv, cap);
            w.linear.z = axis(v.z, target.z, inv, cap);
        }
        let forward = -pose.rot.z_axis;
        let angle = if slice == 0 { forward.cross(heading).y.atan2(forward.dot(heading)) } else { 0.0 };
        let yaw = w.turning.speed(frame, angle, w.spin.y, H, v.y.abs() <= REST_SPEED, self.decay);
        let restore = motion::upright_speed(pose.rot.y_axis.cross(Vec3::Y), w.spin, true, H, self.decay[0]);
        w.spin = supported_spin(w.spin * self.decay[0], vertical, w.support, inv)?;
        // A single tick leaves pose integration to the ordinary step. The
        // sensor and the motor both need the pose at the start of that tick.
        if !SINGLE {
            // Match integrate_pose_from's addition of the zero correction for signed zeros.
            w.pose.pos += (w.linear + Vec3::ZERO) * H;
        }
        Some(restore.with_y(yaw))
    }

    fn scalar(&self, runner: &mut Runner) -> Option<()> {
        let b = self.b;
        let i = runner.motion.body;
        let mut inverse = b.inv_inertia[i];
        for slice in self.frame.schedule.slice..self.frame.schedule.count {
            let goal = self.targets::<false>(runner, slice)?;
            let w = &mut runner.motion;
            w.spin = torque(w.spin, inverse, goal);
            let turn = Quat::from_scaled_axis((w.spin + Vec3::ZERO) * H);
            if turn != Quat::IDENTITY {
                let axes = w.pose.rot;
                let momentum = axes * (b.local_inertia(i) * (axes.transpose() * w.spin));
                let deflection = inverse * w.spin.cross(momentum) * (0.5 * H * H);
                if deflection.length_squared() > TRAPEZOID { return None; }
                w.rot = (turn * w.rot).normalize();
                w.pose.rot = Mat3::from_quat(w.rot);
                inverse = w.pose.rot * b.local_inverse(i) * w.pose.rot.transpose();
                w.spin = inverse * momentum;
            }
        }
        Some(())
    }

    fn packed(&self, group: &mut [Runner; 4]) -> Option<()> {
        let mut angular = angular::Group::new(self.b, group.each_ref().map(|r| r.motion.body));
        for slice in self.frame.schedule.slice..self.frame.schedule.count {
            let mut goals = [Vec3::ZERO; 4];
            for (runner, target) in group.iter_mut().zip(&mut goals) { *target = self.targets::<false>(runner, slice)?; }
            let start = group.each_ref().map(|r| r.motion.spin);
            let solved = angular.advance(start, goals)?;
            for (runner, result) in group.iter_mut().zip(solved) {
                let w = &mut runner.motion;
                (w.rot, w.pose.rot, w.spin) = result;
            }
        }
        Some(())
    }
}

// A vertical controller takes its ordinary step in a separate column. With
// zero horizontal input, velocity, tilt and spin, every motor and gravity
// impulse is vertical. Exclude anything that could supply a contact impulse.
impl Step<'_> {
    fn vertical_region(&self, r: &Rig, floor: &Runner) -> Option<Bounds> {
        let d = r.drive;
        if !matches!(d.state, RUNNING | super::JUMPING | super::FREEFALL | super::LANDED)
            || r.jumped_from_climb || r.lowering.is_some() || r.onset || r.pair_speed.is_some()
            || r.floor_velocity != Vec3::ZERO || !r.feedback.sampled { return None; }
        let b = self.b;
        let (_, i, part) = b.slot(d.root)?;
        let m = &b.meta[i];
        let v = b.velocity.linear[i];
        let pose = Pose { pos: b.pos[i], rot: b.rot_mat[i] };
        let root = pose.compose(b.part_pose[part]);
        if !eligible_body(b, i, r) || root.rot.y_axis != Vec3::Y || b.velocity.spin[i] != Vec3::ZERO
            || v.with_y(0.0) != Vec3::ZERO || !v.is_finite() || self.frame.gravity.y > 0.0 { return None; }
        // A falling rig clear of the support spring follows gravity. A
        // launch or compressed spring opposes the fall. Include another
        // gravity interval for the next gather's predicted sweep.
        let dt = self.frame.schedule.count as f32 * H;
        let fall = (v.y.min(0.0) + self.frame.gravity.y * (2.0 * dt)) * dt;
        let drop = fall.min(m.predicted.moved.y) - solver::MARGIN;
        let hull = Bounds::walker_hull(b, i)?;
        let mut region = hull.walker(m.radius, pose, Vec3::Y * drop, Vec3::ZERO, dt)?;
        if region.lo.y <= floor.origin.y + floor.half.y { return None; }
        let radius = floor::Footprint::radius(d.size * 0.5).max(climb::reach(d.is_r15, true));
        region = region.join(Bounds { lo: root.pos - Vec3::splat(radius), hi: root.pos + Vec3::splat(radius) });
        let edge = (region.hi - floor.origin).max(floor.origin - region.lo);
        if edge.x >= floor.half.x || edge.z >= floor.half.z { return None; }
        // Nothing else may be above the rig or below it, apart from the floor.
        region.lo.y = f32::MIN;
        region.hi.y = f32::MAX;
        Some(region)
    }
}

pub(in crate::world::physics) fn begin(state: &State, count: usize) {
    if let Some(handle) = &state.humanoids.control {
        let mut controls = handle.borrow_mut();
        let n = controls.rigs.len();
        let ticks = n * count;
        let batch = &mut controls.walkers;
        batch.pending = false;
        batch.rig_ticks += ticks;
        if let Some(stats) = &mut batch.stats {
            stats.frames += n;
            stats.seen.clear();
            stats.seen.resize(n, false);
        }
    }
}

pub(in crate::world::physics) fn finish(state: &State, b: &mut Bodies, frame: Frame<'_>) {
    let Some(handle) = &state.humanoids.control else { return };
    let mut controls = handle.borrow_mut();
    let Controllers { walkers: batch, rigs, .. } = &mut *controls;
    if std::mem::take(&mut batch.pending) {
        if batch.check {
            for runner in &batch.results {
                let w = &runner.motion;
                let i = w.body;
                let number = state.sched.frame;
                assert_eq!(b.pos[i].to_array().map(f32::to_bits), w.pose.pos.to_array().map(f32::to_bits), "walk position {i} frame {number}");
                assert_eq!(b.rot[i].to_array().map(f32::to_bits), w.rot.to_array().map(f32::to_bits), "walk rotation {i} frame {number}");
                assert_eq!(b.velocity.linear[i].to_array().map(f32::to_bits), w.linear.to_array().map(f32::to_bits), "walk velocity {i} frame {number}");
                assert_eq!(b.velocity.spin[i].to_array().map(f32::to_bits), w.spin.to_array().map(f32::to_bits), "walk omega {i} frame {number}");
                let r = &rigs[runner.index];
                assert_eq!(r.support_speed.map(f32::to_bits), Some(w.support.to_bits()), "walk support {i} frame {number}");
                assert_eq!(r.relative.to_array().map(f32::to_bits), w.relative.to_array().map(f32::to_bits), "walk relative {i} frame {number}");
                assert_eq!(r.floor_offset.to_array().map(f32::to_bits), w.offset.to_array().map(f32::to_bits), "walk floor {i} frame {number}");
                assert_eq!(r.feedback.ground, w.feedback.ground);
                assert_eq!(r.feedback.speed.to_bits(), w.feedback.speed.to_bits());
                assert_eq!(r.feedback.spin.to_bits(), w.feedback.spin.to_bits());
            }
        } else {
            commit(b, batch, rigs, frame, state.sched.frame);
        }
    }
    if let Some(stats) = &batch.stats {
        eprintln!("WALK {} {} {} {} {} {} {} {}", state.sched.frame, batch.rig_ticks, batch.full_ticks, batch.direct_ticks,
            stats.frames, stats.whole, stats.tails, stats.direct);
    }
}

// A separate drive may have already taken its entire coarse step. Check its
// *solved* position and velocity, including any promotion that could cut the
// step short. Keep the ordinary first slice and all its mover feedback.
fn finished_drive(b: &Bodies, i: BodyId, frame: Frame<'_>) -> Option<Bounds> {
    let m = &b.meta[i];
    if m.held || !m.valid || m.contact || m.invalid_rotation || !m.constrained || m.through < frame.schedule.count
        || m.first || m.parts.len() != 1 || m.board.is_some() { return None; }
    let velocity = b.velocity.linear[i];
    let FlightShape::Cube { speed_cut } = m.flight_shape else { return None };
    if m.driven_rate.ceiling != Some(m.stride) || physics::cube_stride(velocity, speed_cut) != m.stride { return None; }
    let remaining = frame.schedule.slice..frame.schedule.count;
    if remaining.clone().any(|slice| m.clock().starting(frame.schedule.first + slice).is_some()) { return None; }
    let dt = remaining.len() as f32 * H;
    let pose = Pose { pos: b.pos[i], rot: b.rot_mat[i] };
    Bounds::walker_hull(b, i)?.walker(m.radius, pose, (velocity + frame.gravity * dt) * dt, b.velocity.spin[i], dt)
}

pub(in crate::world::physics) fn advance(scene: &mut Physics, state: &State, frame: Frame<'_>) -> bool {
    let Some(handle) = &state.humanoids.control else { return false };
    let mixed = frame.schedule.slice != 0;
    if frame.air.is_some() || scene.bodies.next_generation || !scene.bodies.drive_samples.is_empty()
        || !scene.broad.pairs.is_empty() || !scene.broad.held.is_empty() || !scene.broad.touch_pairs.is_empty()
        || scene.events.touch_groups(state, frame.workspace).is_some() { return false; }
    if mixed {
        if frame.schedule.count <= frame.schedule.slice || scene.sources.active_count() != 2
            || !scene.sources.invalid_rotations.get_mut().is_empty() { return false; }
    } else if !scene.sources.only_source() { return false; }
    let mut controls = handle.borrow_mut();
    let Controllers { rigs, steady, activity, translation, walkers: batch, .. } = &mut *controls;
    let b = &mut scene.bodies;
    if batch.pending || rigs.is_empty() || !batch.enabled || steady.ordinary_rows() || translation.enabled || (activity.awake.len() != b.awake.len()) != mixed { return false; }
    if mixed {
        batch.stepping.clear();
        batch.stepping.resize(b.meta.len(), false);
    }
    batch.results.clear();
    batch.regions.clear();
    let decay = motion::turn_decay(H);
    let step = Step { state, b, frame, decay };
    let mut split = false;
    let sleeping = activity.awake.len() != rigs.len();
    let asleep = |r: &Rig| sleeping && r.binding.body.is_some_and(|id| b.live(id) && scene.sleep.sleeping(id));
    let mut awake = 0;
    for (index, r) in rigs.iter().enumerate() {
        if asleep(r) { continue; }
        awake += 1;
        if !mixed && r.drive.walk.scaled() == Vec3::ZERO {
            split = true;
            continue;
        }
        let Some(result) = step.prepare(index, r) else { return false };
        if mixed { batch.stepping[result.motion.body] = true; }
        batch.results.push(result);
    }
    if awake != activity.awake.len() { return false; }
    let Some(first) = batch.results.first() else { return false };
    if split {
        let platform = first.platform;
        for r in rigs.iter().filter(|r| !asleep(r) && r.drive.walk.scaled() == Vec3::ZERO) {
            let Some(region) = step.vertical_region(r, first) else { return false };
            if !scene.broad.isolated(region, platform) { return false; }
            batch.regions.push(region);
        }
    }
    let mut remaining = batch.results.as_mut_slice();
    if batch.packed {
        let (groups, tail) = remaining.as_chunks_mut::<4>();
        for group in groups {
            if step.packed(group).is_some() { continue; }
            // An exactly stationary lane skips rotation and normalization.
            // Restart just this group from the bodies, still untouched.
            for runner in group {
                let Some(fresh) = step.prepare(runner.index, &rigs[runner.index]) else { return false };
                *runner = fresh;
                if step.scalar(runner).is_none() { return false; }
            }
        }
        remaining = tail;
    }
    for runner in remaining { if step.scalar(runner).is_none() { return false; } }
    for runner in &batch.results {
        let w = &runner.motion;
        if !w.rot.is_finite() || !w.linear.is_finite() || !w.spin.is_finite() || !w.pose.pos.is_finite()
            || !scene.broad.isolated(runner.region, runner.platform) { return false; }
        batch.regions.push(runner.region);
    }
    if mixed {
        // Only independent LinearVelocity drives may accompany the rigs.
        let mut drives = 0;
        for link in &scene.sources.connections {
            let Some(owner) = state.dom.get(link.owner) else { return false };
            if Some(owner.class) == scene.names.humanoid { continue; }
            let [a, other] = link.bodies;
            if Some(owner.class) != scene.names.linear_velocity || a != other || batch.stepping[a] { return false; }
            drives += 1;
        }
        if drives == 0 { return false; }
        for &i in &b.awake {
            if batch.stepping[i] { continue; }
            let Some(region) = finished_drive(b, i, frame) else { return false };
            batch.regions.push(region);
        }
    }
    if !Bounds::disjoint(&mut batch.regions) { return false; }
    batch.full_ticks += batch.results.len() * (frame.schedule.count - frame.schedule.slice);
    if let Some(stats) = &mut batch.stats {
        if mixed { stats.tails += batch.results.len(); } else { stats.whole += batch.results.len(); }
    }
    if split || batch.check {
        // Hold only while the independent columns take the ordinary path.
        // Leave the actual bodies untouched in check mode.
        batch.pending = true;
        if !batch.check {
            for runner in &batch.results { b.meta[runner.motion.body].held = true; }
        }
        return false;
    }
    if !mixed {
        scene.islands.begin(b.meta.len(), &b.awake);
        scene.driven_bodies.clear();
        scene.sources.world_clock.reset(frame.fixed);
        b.pair_epoch += 1;
        scene.sources.connections.clear();
    }
    commit(b, batch, rigs, frame, state.sched.frame);
    true
}

fn record_control(r: &mut Rig, w: &Walk, number: u64) {
    r.relative = w.relative;
    r.turning = w.turning;
    r.feedback = w.feedback;
    r.support_speed = Some(w.support);
    r.material_frame = Some(number);
    r.parts_frame = Some(number);
    r.walk_plane = None;
    r.touchdown_brake = false;
    r.impulse_lift = None;
    r.floor_offset = w.offset;
    r.floor_lag = Vec3::ZERO;
    r.first_observation = None;
}

fn commit(b: &mut Bodies, batch: &mut Batch, rigs: &mut [Rig], frame: Frame<'_>, number: u64) {
    for runner in &batch.results {
        let r = &mut rigs[runner.index];
        let w = &runner.motion;
        let i = w.body;
        record_control(r, w, number);
        let m = &mut b.meta[i];
        m.held = false;
        m.near = true;
        m.constrained = true;
        m.support = Some(w.floor);
        m.stride = 1;
        m.through = frame.schedule.count;
        m.last_pose_dt = H;
        m.driven_rate.ceiling = Some(0);
        b.meta[w.floor].constrained = true;
        b.correction.linear[i] = Vec3::ZERO;
        b.correction.spin[i] = Vec3::ZERO;
        b.pos[i] = w.pose.pos;
        b.orientation(i, w.rot);
        b.velocity.linear[i] = w.linear;
        b.velocity.spin[i] = w.spin;
        b.place_shapes(i);
    }
    #[cfg(test)]
    { batch.frames += 1; }
}
