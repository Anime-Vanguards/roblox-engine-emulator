use std::ops::Range;
use glam::{Mat3, Quat, Vec3};
use crate::InstanceId;
use super::{collide::{Pose, Shape}, contact::Material};
use crate::world::gravity::{Body, Motion};

pub type BodyId = usize;

pub(super) struct Assembly {
    pub(super) published_awake: usize,
    pub parts: Range<usize>,
    pub shapes: Range<usize>,
    pub world: InstanceId,
    pub root: InstanceId,
    /// Where Studio numbers this body in a two-body island ([`Rank`]).
    pub rank: Rank,
    pub valid: bool,
    pub invalid_rotation: bool,
    pub radius: f32,
    pub mass: f32,
    /// The mass at the last prepared step, whose gravity force the next NextGen step applies.
    pub mass_before: f32,
    /// Multiplies the physical inverse mass to give the joint pose response m^-0.3.
    pub joint_pose_scale: f32,
    pub flight_shape: super::FlightShape,
    pub refresh: bool,
    /// Set when sleep membership is released; the rate selector consumes it on the next prepared step.
    pub woke_since_prepare: bool,
    /// The release came from a filter change (mod.rs `mark_filter_wakes`); it keeps the body's clock instead of the release hold.
    pub filter_wake: bool,
    /// A member's CollisionGroup was written since the body was indexed: the re-index wake is a filter change.
    pub group_written: bool,
    pub first: bool,
    pub anchored: bool,
    pub visual_parts: usize,
    pub prepared: bool,
    pub near: bool,
    /// NextGen: the start velocities of the body's next solve without this frame's script impulses, which enter only
    /// its unconstrained velocity: the linear one after a linear impulse, the spin after an angular one. Dropped after
    /// that solve.
    pub unkicked: Option<(Option<Vec3>, Option<Vec3>)>,
    pub unkicked_fresh: bool,
    /// NextGen: the body's velocity (linear, spin) before this step's mover forces joined it (`Row::applied`). A solve
    /// that is not near anything starts its v0 from it. Cleared at the start of the next NextGen step.
    pub unfolded: Option<(Vec3, Vec3)>,
    pub rate_link: super::rate::RateLink,
    /// Rate accepted by this mechanism on its last physical start; zero before its first start.
    pub last_source_width: u8,
    pub requested_source_width: u8,
    pub source_change: Option<super::rows::SourceChange>,
    pub gravity_samples: super::rate::GravitySamples,
    pub pair_epoch: u64,
    pub stride: usize,
    pub driven_rate: super::rate::DrivenRate,
    pub rate_change: Option<super::rows::RateChange>,
    /// A free-flight band promotion (start tick, width) waiting for its frame to end without contact (`prepare`).
    pub band_hold: Option<(usize, usize)>,
    pub min_edge: f32,
    pub through: usize,
    /// World tick of the first prepared step (CORE-O candidate spring births); `usize::MAX` before it.
    pub born: usize,
    pub flight_end: usize,
    pub early_half_step: bool,
    /// The tick the frame after a pose or velocity write ends on (NextGen).
    pub written_frame_end: Option<usize>,
    /// The deep push-out stride (1 or 2) this part took last frame inside an anchored one, 0 = none (NextGen).
    pub deep_stride: u8,
    /// The free-flight velocity published last frame and the tick that frame ended on (NextGen).
    pub band_velocity: Option<(Vec3, usize)>,
    /// The velocity every NextGen body published last frame and the tick that frame ended on.
    pub published: Option<(Vec3, usize)>,
    /// The published velocity whose band this frame's first contact step keeps, when the frame starts where the last
    /// one ended (NextGen).
    pub band_start: Option<Vec3>,
    /// The swept-box speed cut of a single-part body, for a band picked between frames (NextGen).
    pub band_cut: Option<Vec3>,
    pub flight_drift: crate::world::gravity::FlightDrift,
    pub flight_spin: super::rate::FlightSpin,
    pub contact: bool,
    /// Assembly carrying this body across its leg clearance.
    pub support: Option<BodyId>,
    pub constrained: bool,
    pub held: bool,
    /// Driven by a Humanoid this step: set by the NextGen mechanism walk, cleared in prepare.
    pub humanoid: bool,
    /// Kept awake this step by a drive with a moving target (a LinearVelocity with a nonzero velocity): set when
    /// sources connect, cleared in prepare.
    pub driven_awake: bool,
    pub reframe: bool,
    /// A pose write this frame found the body asleep, so NextGen keeps its contacts (`Contacts::discard_reframed`).
    pub moved_asleep: bool,
    pub changed: bool,
    pub quiet: f32,
    pub recheck: bool,
    pub resized_asleep: bool,
    pub keep_resize_asleep: bool,
    /// Duration applied to the last integrated pose correction, including any rate-change trim.
    pub last_pose_dt: f32,
    pub predicted: Motion,
    pub start: Vec3,
    pub start_rot: Quat,
    pub last_linear: Vec3,
    pub last_spin: Vec3,
    /// A single-part SkateboardPlatform assembly's own force (spec/skateboard.md).
    pub board: Option<super::skateboard::Board>,
    /// The board's controller after this frame's free-flight prediction, kept if the prediction is published.
    pub board_flight: Option<super::skateboard::Board>,
}

/// The order Studio numbers a two-body island's bodies in (nextgen `direct_two_body`): the root comparator's keys for the
/// body's root part (not Massless, RootPriority, then size; joints::root_keys), of equal keys the later made root. Measured
/// in Studio 0.749's solver trace (CONSTRAINTS-A-O zz-probe/pin-order and pin-order-size to -size4: the first body's index):
/// a 2x1x1 part comes before a 1.2-stud cube in either creation order, a 3x0.5x0.5 one before a unit cube, a 2-stud cube
/// before a 2.5x0.5x0.5 part, a 2x2x0.1 plate before a 1.6-stud cube, a 1.1-stud cube before a 3x0.2x0.2 rod (the largest
/// face, not the volume, the longest side, |Size| or the area), a RootPriority 1 cube before a 2x1x1 part, a 2x1x1
/// Massless part after a unit cube, and of two equal parts the later made, whatever their masses or attachments. An
/// assembly of several parts scores the largest face of the box with its inertia per mass: two unit cubes welded 1.5 or 3
/// apart come before a 1.5- or 2.1-stud cube (neither its root part, the sum of its parts' faces nor its extent's face
/// does), a unit cube with a 0.2-stud one welded on after a 1.2-stud cube.
#[derive(Clone, Copy, Default)]
pub struct Rank {
    /// The root part is not Massless.
    pub solid: bool,
    /// The root part's RootPriority.
    pub priority: i64,
    /// The root part's largest face times its Seat, HumanoidRootPart or Torso weight; for several parts the largest face of
    /// the box with the assembly's inertia per mass.
    pub size: f32,
    /// The root part's creation serial.
    pub serial: u32,
}

impl Rank {
    pub fn of(state: &crate::State, reflection: &crate::reflection::Reflection, root: InstanceId, members: usize, body: &Body) -> Rank {
        let Some((solid, priority, face)) = crate::world::joints::root_keys(state, reflection, root) else { return Rank::default() };
        let size = if members > 1 { inertia_box_face(body.inertia, body.mass) } else { face };
        Rank { solid, priority, size, serial: state.dom.at(root).serial }
    }

    /// Whether Studio numbers a body of this rank before one of `other`'s: the first key that differs decides, the higher
    /// first, and of equal keys the later made.
    pub fn before(&self, other: &Rank) -> bool {
        let order = self.solid.cmp(&other.solid)
            .then(self.priority.cmp(&other.priority))
            .then(self.size.partial_cmp(&other.size).unwrap_or(std::cmp::Ordering::Equal))
            .then(self.serial.cmp(&other.serial));
        order != std::cmp::Ordering::Less
    }
}

/// The largest face of the uniform box with `inertia` per `mass`: its sides squared are 6·(Iⱼ + Iₖ − Iᵢ)/m over the
/// principal moments.
fn inertia_box_face(inertia: Mat3, mass: f32) -> f32 {
    let m = f64::from(mass);
    let [p1, p2, p3] = principal_moments(inertia);
    let a2 = 6.0 * (p2 + p3 - p1) / m;
    let b2 = 6.0 * (p1 + p3 - p2) / m;
    (a2.max(0.0) * b2.max(0.0)).sqrt() as f32
}

/// A symmetric 3x3's eigenvalues, ascending (the trigonometric closed form). The matrix is symmetrised first: a turned f32
/// inertia is not quite, and at a repeated moment the closed form turns that into an error of its square root.
fn principal_moments(inertia: Mat3) -> [f64; 3] {
    let cols = inertia.to_cols_array().map(f64::from);
    let e = |r: usize, c: usize| (cols[c * 3 + r] + cols[r * 3 + c]) / 2.0;
    let off = e(0, 1).powi(2) + e(0, 2).powi(2) + e(1, 2).powi(2);
    let mut moments = if off == 0.0 {
        [e(0, 0), e(1, 1), e(2, 2)]
    } else {
        let q = (e(0, 0) + e(1, 1) + e(2, 2)) / 3.0;
        let p = (((e(0, 0) - q).powi(2) + (e(1, 1) - q).powi(2) + (e(2, 2) - q).powi(2) + 2.0 * off) / 6.0).sqrt();
        let b = |r: usize, c: usize| (e(r, c) - if r == c { q } else { 0.0 }) / p;
        let det = b(0, 0) * (b(1, 1) * b(2, 2) - b(1, 2) * b(2, 1)) - b(0, 1) * (b(1, 0) * b(2, 2) - b(1, 2) * b(2, 0))
            + b(0, 2) * (b(1, 0) * b(2, 1) - b(1, 1) * b(2, 0));
        let phi = (det / 2.0).clamp(-1.0, 1.0).acos() / 3.0;
        let high = q + 2.0 * p * phi.cos();
        let low = q + 2.0 * p * (phi + 2.0 * std::f64::consts::PI / 3.0).cos();
        [low, 3.0 * q - high - low, high]
    };
    moments.sort_by(f64::total_cmp);
    moments
}

impl Assembly {
    /// Replace this assembly's contribution to Workspace:GetNumAwakeParts.
    pub fn publish_awake(&mut self, total: &mut usize, count: usize) {
        if self.published_awake != count {
            *total = *total - self.published_awake + count;
            self.published_awake = count;
        }
    }

    /// Studio 0.747 events/awake-visual-members counts every welded follower, including massless visual parts.
    pub fn member_count(&self) -> usize { self.parts.len() + self.visual_parts }
    pub fn clock(&self) -> super::rows::Clock {
        let clock = self.driven_rate.clock(super::rows::Clock { stride: self.stride, rate_change: self.rate_change, source_change: self.source_change });
        if self.rate_link == super::rate::RateLink::Free { self.flight_spin.clock(clock) } else { clock }
    }
}

pub(super) enum FloorGeometry {
    Collider,
    /// One member represents the whole part for rays, including all of its sharp hulls.
    Mesh(Box<MeshFloor>),
    OtherMeshPiece,
}

pub(super) struct MeshFloor {
    pub size: Vec3,
    pub centre: Vec3,
    pub half: Vec3,
}

impl MeshFloor {
    pub fn bind(state: &crate::State, solid: &crate::world::query::Solid, pieces: &mut [Collider]) {
        let Some((first, rest)) = pieces.split_first_mut() else { return };
        let size = solid.half_extents() * 2.0;
        let Some((centre, extent)) = crate::meshes_collision::query_bounds(state, solid.part, size) else { return };
        first.floor_geometry = FloorGeometry::Mesh(Box::new(Self { size, centre, half: extent * 0.5 }));
        for piece in rest { piece.floor_geometry = FloorGeometry::OtherMeshPiece; }
    }
}

pub struct Collider {
    pub body: BodyId,
    pub part: InstanceId,
    pub serial: u32,
    pub entered: u64,
    pub shape: Shape,
    pub(super) floor_geometry: FloorGeometry,
    /// Origin and axes in the part's local frame. Convex pieces of a part have separate poses.
    pub(super) local: Pose,
    pub(super) from_body: Pose,
    pub pose: Pose,
    /// Index in the assembly's flat parts array, also addressing part_pose and part_shapes.
    pub part_index: usize,
    pub centre: Vec3,
    pub half: Vec3,
    pub group: u32,
    pub mask: u32,
    pub collidable: bool,
    pub can_touch: bool,
    pub interested: bool,
    pub(super) material: Material,
}

impl Collider {
    pub fn allows(&self, other: &Self) -> bool {
        // An unregistered group has id -1. PhysicsService and WorldRoot queries allow such a pair.
        self.group == 0 || other.group == 0 || self.mask & other.group != 0 && other.mask & self.group != 0
    }
}

#[derive(Default)]
pub(super) struct Velocities {
    pub linear: Vec<Vec3>,
    pub spin: Vec<Vec3>,
}

const NONE: usize = usize::MAX;

#[derive(Default)]
struct Ranges(Vec<Range<usize>>);

impl Ranges {
    fn resize(&mut self, old: Range<usize>, len: usize, end: usize) -> Range<usize> {
        if old.len() == len { return old; }
        self.give(old);
        self.take(len, end)
    }

    fn take(&mut self, len: usize, end: usize) -> Range<usize> {
        if len != 0 && let Some(i) = self.0.iter().position(|r| r.len() >= len) {
            let start = self.0[i].start;
            self.0[i].start += len;
            if self.0[i].is_empty() { self.0.remove(i); }
            start..start + len
        } else { end..end + len }
    }

    fn give(&mut self, mut range: Range<usize>) {
        if range.is_empty() { return; }
        let mut i = self.0.partition_point(|r| r.start < range.start);
        if i > 0 && self.0[i - 1].end == range.start {
            i -= 1;
            range.start = self.0.remove(i).start;
        }
        if i < self.0.len() && self.0[i].start == range.end { range.end = self.0.remove(i).end; }
        self.0.insert(i, range);
    }
}

fn put<T>(items: &mut Vec<T>, at: usize, item: T) {
    if at == items.len() { items.push(item); } else { items[at] = item; }
}

/// The NextGen solver's pose step on a body's raw turn `v`, before any trapezoid or settled turn: the series branch of
/// Studio 0.749's turn map ([`crate::world::gravity::series_angle`]) about v, the angle itself above 0.3 rad. The spin is
/// the one after this step's damping. In Roblox's solver trace (FRICTION-O) balls rolling at 13 and 14 rad/s on 60 Hz
/// steps turned by this series to about 1e-7 a frame; rolling/ball-floor's per-frame rotation error fell from 5.7e-6 to
/// 5e-8 rad with it, and a free 10 rad/s spin at 60 Hz (gravity/spin-principal) falls short by the same law.
pub(super) fn series_turn(v: Vec3) -> Quat {
    match crate::world::gravity::series_angle(f64::from(v.length())) {
        Some(turned) => Quat::from_axis_angle(v / v.length(), turned as f32),
        None => Quat::from_scaled_axis(v),
    }
}

/// NextGen moves a pose by its position correction and then by its velocity, in two float32 adds
/// ([`Bodies::integrate_pose_from`]). `REE_POSE_SPLIT=0` restores the single add of (v + c)·dt, and with it the slide
/// allowance floor that was fitted to it (`nextgen::slide_allowance_floor`).
pub(crate) fn split_pose_on() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    crate::env_track::cached(crate::env_track::Key::REE_POSE_SPLIT, &ON, |value| value != Some("0"))
}

fn cross_matrix(v: Vec3) -> Mat3 {
    Mat3::from_cols(Vec3::new(0.0, v.z, -v.y), Vec3::new(-v.z, 0.0, v.x), Vec3::new(v.y, -v.x, 0.0))
}

/// Solve v = dt * (spin + end_spin(v)) / 2 at fixed world angular momentum.
/// In the two seed-108 wedge takes this removed most of the orientation error on all 29 held-out steps.
/// The legacy solver keeps two Newton corrections. The Next Generation solver converges the root: in both Studio 0.749
/// fuzz/torque-spin-844 takes (a 1 x 0.2 x 0.2 cylinder under Torque (2, 0, -10), about 300 rad/s after four fine
/// steps) two corrections left the first frame 0.00122 off in the quaternion and 1.97 rad/s in spin; the converged root
/// is within 0.000039 and 0.054 rad/s.
fn trapezoidal_turn(spin: Vec3, momentum: Vec3, inverse: Mat3, dt: f32, explicit: Quat, corrections: usize) -> Quat {
    let half_dt = 0.5 * dt;
    let end_spin = explicit * (inverse * (explicit.conjugate() * momentum));
    let mut v = (spin + end_spin) * half_dt;
    let mut best = explicit;
    let mut best_error = (v - spin * dt).length_squared();
    let momentum_cross = cross_matrix(momentum);
    for iteration in 0..=corrections {
        let turn = Quat::from_scaled_axis(v);
        let rotation = Mat3::from_quat(turn);
        let end_inverse = rotation * inverse * rotation.transpose();
        let end_spin = end_inverse * momentum;
        let residual = v - (spin + end_spin) * half_dt;
        let error = residual.length_squared();
        if error < best_error {
            best = turn;
            best_error = error;
        }
        let angle2 = v.length_squared();
        if iteration == corrections || !error.is_finite() || error <= 1e-12 * (1.0 + angle2) { break; }

        // The left Jacobian of exp(v) converts an increment of v to a world-space infinitesimal rotation.
        let (a, b) = if angle2 < 0.0001 {
            (0.5 - angle2 / 24.0, 1.0 / 6.0 - angle2 / 120.0)
        } else {
            let angle = angle2.sqrt();
            let (sin, cos) = angle.sin_cos();
            ((1.0 - cos) / angle2, (angle - sin) / (angle2 * angle))
        };
        let cross = cross_matrix(v);
        let left = Mat3::IDENTITY + cross * a + (cross * cross) * b;
        let derivative = Mat3::IDENTITY - ((end_inverse * momentum_cross - cross_matrix(end_spin)) * left) * half_dt;
        let det = derivative.determinant();
        if !det.is_finite() || det.abs() < 1e-8 { break; }
        let next = v - derivative.inverse() * residual;
        if !next.is_finite() { break; }
        v = next;
    }
    best
}

/// The same axis, the angle times `fraction`. Reads the angle with atan2: acos(w) loses the small turns.
fn scale_turn(turn: Quat, fraction: f32) -> Quat {
    let vector = turn.xyz();
    let sine = vector.length();
    if sine == 0.0 { return turn; }
    Quat::from_axis_angle(vector / sine, 2.0 * sine.atan2(turn.w) * fraction)
}

/// The turn a NextGen solver body ends its step with, by the small branch of Studio 0.749's turn map
/// ([`crate::world::gravity::small_angle`]): atan below 0.01 rad about its own axis, kept as it is above. Reads the angle
/// with atan2: acos(w) loses the small turns.
fn small_turn(turn: Quat) -> Quat {
    let vector = turn.xyz();
    let sine = vector.length();
    let angle = 2.0 * sine.atan2(turn.w);
    match crate::world::gravity::small_angle(f64::from(angle)) {
        Some(mapped) if sine > 0.0 => Quat::from_axis_angle(vector / sine, mapped as f32),
        _ => turn,
    }
}

#[derive(Default)]
pub(super) struct Pieces {
    pub masses: Vec<crate::world::gravity::LocalMass>,
    pub poses: Vec<Pose>,
    pub ranges: Vec<Range<usize>>,
    pub colliders: Vec<Collider>,
}

impl Pieces {
    pub fn clear(&mut self) { self.masses.clear(); self.poses.clear(); self.ranges.clear(); self.colliders.clear(); }
}

#[derive(Default)]
pub(super) struct Bodies {
    pub pair_epoch: u64,
    pub observed: bool,
    pub endpoints: super::endpoint::Endpoints,
    pub mixed: usize,
    pub changes: Vec<super::rows::BodyChange>,
    pub meta: Vec<Assembly>,
    pub parts: Vec<InstanceId>,
    pub part_mass: Vec<crate::world::gravity::LocalMass>,
    pub part_pose: Vec<Pose>,
    pub part_shapes: Vec<Range<usize>>,
    pub shapes: Vec<Collider>,
    pub pos: Vec<Vec3>,
    pub rot: Vec<Quat>,
    pub rot_mat: Vec<Mat3>,
    pub velocity: Velocities,
    pub drive_samples: super::rows::DriveSamples,
    pub before_contact_forces: Velocities,
    pub correction: Velocities,
    pub inv_mass: Vec<f32>,
    pub inv_inertia: Vec<Mat3>,
    local_inverse: Vec<Mat3>,
    local_inertia: Vec<Mat3>,
    pub awake: Vec<BodyId>,
    awake_slot: Vec<usize>,
    vacant: Vec<BodyId>,
    part_space: Ranges,
    shape_space: Ranges,
    pub by_part: Vec<Option<(InstanceId, BodyId, usize)>>,
    /// The world steps with the Next Generation solver: a pose-corrected link turns by the settled turn, and
    /// [`trapezoidal_turn`] converges its root.
    pub next_generation: bool,
    /// While set above the pose step, the whole step a trimmed turn is integrated over ([`Bodies::integrate_trimmed_pose`]).
    turn_dt: f32,
}

#[inline(always)]
fn clean_f32(v: f32) -> bool {
    let bits = v.to_bits();
    (bits & 0x7fff_ffff) < 0x7f80_0000 && bits != 0x8000_0000
}

#[inline]
fn clean_vec3(v: Vec3) -> bool {
    clean_f32(v.x) && clean_f32(v.y) && clean_f32(v.z)
}

#[inline]
fn clean_mat3(m: Mat3) -> bool {
    clean_vec3(m.x_axis) && clean_vec3(m.y_axis) && clean_vec3(m.z_axis)
}

impl Bodies {
    pub fn notice(&mut self, body: BodyId, kind: super::rows::BodyChangeKind) {
        if self.observed {
            self.changes.push(super::rows::BodyChange { body, root: self.meta[body].root, kind });
        }
    }

    #[cfg(test)]
    pub fn add(&mut self, world: InstanceId, parts: &[InstanceId], body: Body, anchored: bool) -> BodyId {
        self.install(None, world, parts, body, anchored.then_some(parts[0]), &mut Pieces::default())
    }

    pub fn valid(body: &Body) -> bool {
        body.mass.is_finite() && body.mass > 0.0 && body.mass.recip().is_finite()
            && body.centre.is_finite() && body.inertia.is_finite()
    }

    pub fn install(&mut self, reuse: Option<BodyId>, world: InstanceId, members: &[InstanceId], body: Body,
        anchor: Option<InstanceId>, pieces: &mut Pieces) -> BodyId {
        let anchored = anchor.is_some();
        let id = reuse.or_else(|| self.vacant.pop()).unwrap_or(self.pos.len());
        let old_parts = reuse.map_or(0..0, |id| self.meta[id].parts.clone());
        let old_shapes = reuse.map_or(0..0, |id| self.meta[id].shapes.clone());
        let recheck = reuse.is_some_and(|id| self.meta[id].recheck && !anchored) && self.parts[old_parts.clone()] == *members;
        let same_members = reuse.is_some() && self.parts[old_parts.clone()] == *members;
        let quiet = reuse.filter(|_| recheck).map_or(0.0, |id| self.meta[id].quiet);
        let parts = self.part_space.resize(old_parts, members.len(), self.parts.len());
        let shapes = self.shape_space.resize(old_shapes, pieces.colliders.len(), self.shapes.len());
        let valid = Self::valid(&body) && pieces.poses.iter().all(|p| p.pos.is_finite() && p.rot.is_finite());
        let inverse_mass = if valid && !anchored { body.mass.recip() } else { 0.0 };
        let inverse = self.solver_inverse_inertia(inverse_mass, body.inertia);
        let root = anchor.unwrap_or_else(|| members[0]);
        let previous = reuse.map(|id| &self.meta[id]).filter(|m| m.root == root && m.anchored == anchored);
        let first = previous.is_none_or(|m| m.first);
        let woke_since_prepare = previous.is_some_and(|m| m.world == world && m.woke_since_prepare);
        let filter_wake = woke_since_prepare && previous.is_some_and(|m| m.filter_wake);
        let rate_change = previous.and_then(|m| m.rate_change);
        let early_half_step = previous.is_some_and(|m| m.early_half_step);
        let mass_before = previous.filter(|_| same_members).map_or(body.mass, |m| m.mass_before);
        let born = previous.map_or(usize::MAX, |m| m.born);
        let written_frame_end = previous.and_then(|m| m.written_frame_end);
        put(&mut self.meta, id, Assembly {
            published_awake: 0, woke_since_prepare, filter_wake,
            group_written: false,
            moved_asleep: false,
            support: None,
            band_hold: None,
            root, mass: body.mass, mass_before, joint_pose_scale: if inverse_mass > 0.0 { body.mass.powf(0.7) } else { 1.0 },
            valid, invalid_rotation: false, visual_parts: 0, world, parts: parts.clone(), shapes: shapes.clone(),
            first, anchored, refresh: true, prepared: false, near: false, unkicked: None, unkicked_fresh: false, unfolded: None, rate_link: super::rate::RateLink::Free, last_source_width: 0, requested_source_width: 4, source_change: None, gravity_samples: Default::default(), pair_epoch: 0, stride: 1, driven_rate: Default::default(), rate_change, min_edge: f32::INFINITY, through: 0, born, flight_end: 0, contact: false, constrained: false, held: false, humanoid: false, driven_awake: false, reframe: false, changed: false, quiet, recheck, resized_asleep: false, keep_resize_asleep: false, radius: 0.0,
            last_pose_dt: 0.0, flight_shape: super::FlightShape::Other, flight_drift: Default::default(), flight_spin: Default::default(), early_half_step, start: body.centre, start_rot: Quat::IDENTITY, last_linear: Vec3::ZERO, last_spin: Vec3::ZERO, board: None, board_flight: None,
            written_frame_end,
            rank: Rank::default(),
            deep_stride: 0,
            band_velocity: None,
            published: None,
            band_start: None,
            band_cut: None,
            predicted: Motion { linear: Vec3::ZERO, omega: Vec3::ZERO, moved: Vec3::ZERO, single_position: None, turn: Quat::IDENTITY, centre: None, rotation: None },
        });
        put(&mut self.pos, id, body.centre);
        put(&mut self.rot, id, Quat::IDENTITY);
        put(&mut self.rot_mat, id, Mat3::IDENTITY);
        put(&mut self.velocity.linear, id, Vec3::ZERO);
        put(&mut self.velocity.spin, id, Vec3::ZERO);
        put(&mut self.before_contact_forces.linear, id, Vec3::ZERO);
        put(&mut self.before_contact_forces.spin, id, Vec3::ZERO);
        put(&mut self.correction.linear, id, Vec3::ZERO);
        put(&mut self.correction.spin, id, Vec3::ZERO);
        put(&mut self.inv_mass, id, inverse_mass);
        put(&mut self.local_inverse, id, inverse);
        put(&mut self.local_inertia, id, body.inertia);
        put(&mut self.inv_inertia, id, inverse);
        put(&mut self.awake_slot, id, NONE);
        for (index, &part) in parts.clone().zip(members) {
            put(&mut self.parts, index, part);
            let slot = part.index as usize;
            if self.by_part.len() <= slot { self.by_part.resize(slot + 1, None); }
            self.by_part[slot] = Some((part, id, index));
        }
        for (index, mass) in parts.clone().zip(pieces.masses.drain(..)) { put(&mut self.part_mass, index, mass); }
        for (index, pose) in parts.clone().zip(pieces.poses.drain(..)) { put(&mut self.part_pose, index, pose); }
        for (index, r) in parts.clone().zip(pieces.ranges.drain(..)) { put(&mut self.part_shapes, index, shapes.start + r.start..shapes.start + r.end); }
        for (index, mut c) in shapes.zip(pieces.colliders.drain(..)) {
            c.body = id;
            c.part_index += parts.start;
            put(&mut self.shapes, index, c);
        }
        if inverse_mass != 0.0 { self.activate(id); }
        id
    }

    pub fn activate(&mut self, id: BodyId) {
        if self.awake_slot[id] == NONE {
            self.awake_slot[id] = self.awake.len();
            self.awake.push(id);
        }
    }

    fn deactivate(&mut self, id: BodyId) {
        let at = std::mem::replace(&mut self.awake_slot[id], NONE);
        if at != NONE {
            self.awake.swap_remove(at);
            if let Some(&moved) = self.awake.get(at) { self.awake_slot[moved] = at; }
        }
    }

    pub fn invalidate(&mut self, id: BodyId) {
        self.meta[id].valid = false;
        self.deactivate(id);
    }

    pub fn compact_awake(&mut self, sleep: &super::sleep::Sleep) {
        let mut i = 0;
        while i < self.awake.len() {
            let id = self.awake[i];
            if sleep.sleeping(id) { self.deactivate(id); } else { i += 1; }
        }
    }

    pub fn visual_count(&mut self, id: BodyId, count: usize) {
        let previous = std::mem::replace(&mut self.meta[id].visual_parts, count);
        if count != 0 && previous == 0 { self.mixed += 1; }
        if count == 0 && previous != 0 { self.mixed -= 1; }
    }

    pub fn retire(&mut self, id: BodyId, reserved: bool) {
        self.visual_count(id, 0);
        self.drive_samples.discard(id);
        self.deactivate(id);
        let m = &mut self.meta[id];
        for &part in &self.parts[m.parts.clone()] { self.by_part[part.index as usize] = None; }
        for s in &mut self.shapes[m.shapes.clone()] {
            s.shape = Shape::Box { half: Vec3::ZERO };
            s.floor_geometry = FloorGeometry::Collider;
        }
        m.valid = false;
        if !reserved {
            self.part_space.give(std::mem::replace(&mut m.parts, 0..0));
            self.shape_space.give(std::mem::replace(&mut m.shapes, 0..0));
            self.vacant.push(id);
        }
    }

    pub fn find(&self, part: InstanceId) -> Option<BodyId> {
        self.slot(part).map(|(_, id, _)| id)
    }

    pub fn live(&self, id: BodyId) -> bool { self.meta.get(id).is_some_and(|m| m.valid) }

    pub fn slot(&self, part: InstanceId) -> Option<(InstanceId, BodyId, usize)> {
        self.by_part.get(part.index as usize).copied().flatten().filter(|(p, _, _)| *p == part)
    }

    #[inline]
    pub fn place_shapes(&mut self, id: BodyId) {
        let pos = self.pos[id];
        if self.rot[id].to_array().map(f32::to_bits) == Quat::IDENTITY.to_array().map(f32::to_bits) {
            for shape in &mut self.shapes[self.meta[id].shapes.clone()] {
                shape.pose = if clean_vec3(shape.from_body.pos) && clean_mat3(shape.from_body.rot) {
                    Pose { pos: pos + shape.from_body.pos, rot: shape.from_body.rot }
                } else {
                    Pose { pos: pos + Mat3::IDENTITY * shape.from_body.pos, rot: Mat3::IDENTITY * shape.from_body.rot }
                };
            }
        } else {
            let rot = self.rot_mat[id];
            let clean_rot = clean_mat3(rot);
            for shape in &mut self.shapes[self.meta[id].shapes.clone()] {
                shape.pose = if clean_rot && shape.from_body.pos == Vec3::ZERO && shape.from_body.rot == Mat3::IDENTITY {
                    Pose { pos: pos + Vec3::ZERO, rot }
                } else {
                    Pose { pos: pos + rot * shape.from_body.pos, rot: rot * shape.from_body.rot }
                };
            }
        }
    }

    /// Point velocity before this physical interval's gravity and angular damping.
    pub fn incoming_at(&self, id: BodyId, offset: Vec3) -> Vec3 {
        let v = if self.inv_mass[id] == 0.0 { &self.velocity } else { &self.before_contact_forces };
        v.linear[id] + v.spin[id].cross(offset)
    }

    #[inline]
    pub fn momentum(&self, id: BodyId) -> Vec3 {
        self.angular_impulse(id, self.velocity.spin[id])
    }

    pub fn angular_impulse(&self, id: BodyId, delta_world_spin: Vec3) -> Vec3 {
        let r = self.rot_mat[id];
        r * (self.local_inertia[id] * (r.transpose() * delta_world_spin))
    }

    /// Like `angular_impulse`, but through the diagonal of the inertia read in `frame` (a part's
    /// world axes), products of inertia dropped.
    pub fn diagonal_angular_impulse(&self, id: BodyId, frame: Mat3, delta_world_spin: Vec3) -> Vec3 {
        let r = frame.transpose() * self.rot_mat[id];
        let local = r * self.local_inertia[id] * r.transpose();
        let diagonal = Mat3::from_diagonal(Vec3::new(local.x_axis.x, local.y_axis.y, local.z_axis.z));
        frame * (diagonal * (frame.transpose() * delta_world_spin))
    }
    /// The body-frame inertia (its principal moments for a single part).
    pub fn local_inertia(&self, id: BodyId) -> Mat3 { self.local_inertia[id] }

    pub fn world_body(&self, id: BodyId) -> Body {
        let r = Mat3::from_quat(self.rot[id]);
        Body { mass: self.meta[id].mass, centre: self.pos[id], inertia: r * self.local_inertia[id] * r.transpose() }
    }

    pub fn set_frame(&mut self, id: BodyId, body: Body) {
        self.meta[id].flight_end = 0;
        if self.meta[id].mass != body.mass {
            self.meta[id].mass = body.mass;
            self.meta[id].joint_pose_scale = if !self.meta[id].anchored && body.mass.is_finite() && body.mass > 0.0 { body.mass.powf(0.7) } else { 1.0 };
        }
        if !self.meta[id].anchored { self.inv_mass[id] = body.mass.recip(); }
        self.pos[id] = body.centre;
        self.rot[id] = Quat::IDENTITY;
        self.rot_mat[id] = Mat3::IDENTITY;
        self.local_inertia[id] = body.inertia;
        let inverse = self.solver_inverse_inertia(self.inv_mass[id], body.inertia);
        self.local_inverse[id] = inverse;
        self.inv_inertia[id] = inverse;
        self.meta[id].refresh = true;
        self.meta[id].quiet = 0.0;
    }

    fn inverse_inertia(inverse_mass: f32, inertia: Mat3) -> Mat3 {
        if inverse_mass == 0.0 { return Mat3::ZERO; }
        crate::world::gravity::finite_inverse_inertia(inertia).unwrap_or(Mat3::ZERO)
    }

    /// The inverse a body's inertia gets: the cofactor form under the NextGen solver (gravity::solver_mass).
    fn solver_inverse_inertia(&self, inverse_mass: f32, inertia: Mat3) -> Mat3 {
        if !(self.next_generation && crate::world::gravity::scaled_solver_inertia_on()) { return Self::inverse_inertia(inverse_mass, inertia); }
        if inverse_mass == 0.0 { return Mat3::ZERO; }
        crate::world::gravity::solver_inverse_inertia(inertia).unwrap_or(Mat3::ZERO)
    }

    pub fn rotate(&mut self, id: BodyId, turn: Quat) {
        if turn == Quat::IDENTITY { return; }
        self.orientation(id, (turn * self.rot[id]).normalize());
    }

    /// The acceleration that takes gravity's place for this body: `g` itself unless it is a SkateboardPlatform.
    pub fn own_gravity(&self, id: BodyId, g: Vec3) -> Vec3 {
        match &self.meta[id].board {
            Some(board) => board.acceleration(self.rot_mat[id], g, self.velocity.linear[id], self.meta[id].mass),
            None => g,
        }
    }

    /// Advances a SkateboardPlatform's Steer controller by a solver step of `dt` from the spin at the start of the step.
    /// The impulse goes in after the step's damping: `add_steer`.
    pub fn steer(&mut self, id: BodyId, dt: f32) -> Option<Vec3> {
        let (rotation, spin) = (self.rot_mat[id], self.velocity.spin[id]);
        self.meta[id].board.as_mut()?.steer(rotation, spin, dt)
    }

    pub fn add_steer(&mut self, id: BodyId, impulse: Option<Vec3>) {
        if let Some(impulse) = impulse { self.velocity.spin[id] += self.inv_inertia[id] * impulse; }
    }

    pub fn apply_gravity(&mut self, id: BodyId, g: Vec3, dt: f32) {
        let parts = &self.meta[id].parts;
        // A NextGen assembly in the solve takes the force form at its summed mass, as in flight (gravity::flight_steps).
        let assembly = self.next_generation && crate::world::gravity::assembly_gravity_on();
        let mass = (parts.len() == 1 || assembly).then(|| (self.meta[id].mass, self.inv_mass[id]));
        self.velocity.linear[id] += crate::world::gravity::gravity_delta(g, dt, mass);
    }

    pub fn integrate_pose(&mut self, id: BodyId, dt: f32) {
        self.integrate_pose_from(id, self.pos[id], dt, dt);
    }

    /// A step that a faster start in the same callback cuts to `dt` of its `step_dt`. Studio 0.749 turns a free
    /// trapezoid body over the whole old step and keeps the fraction dt / step_dt of that turn. r1126-block f4-f5 (a
    /// Torque spin-up promoted from 60 to 120 Hz, with 1.5 old impulses) fits that to 1.0e-3 of the rotation matrix, where
    /// a half-width trapezoid is 1.5e-2 off. The fraction is sharp (0.49 and 0.51 are 1.0e-2 and 7.9e-3 off).
    pub fn integrate_trimmed_pose(&mut self, id: BodyId, dt: f32, step_dt: f32) {
        let whole = self.next_generation && step_dt > dt;
        self.turn_dt = if whole { step_dt } else { 0.0 };
        self.integrate_pose_from(id, self.pos[id], dt, dt);
        self.turn_dt = 0.0;
    }

    /// Under NextGen the physical part of a pose-corrected turn is the implicit trapezoid of a free part
    /// ([`crate::world::gravity::settled_turn`]).
    ///
    /// Under NextGen the position moves in two float32 adds, the position correction first and then the velocity step:
    /// a frictionless block sliding at 32 stud/s on a floor (friction/weights-body-zero, residue 2) lands on Studio's
    /// exact frame-end y on 72 of 72 steady sliding frames from Studio's own frame-start y, maxCorr and vy. One add of
    /// (v + c)·dt misses 21 of them by 1 or 2 float32 ulps, and the velocity step first misses 2 (FRICTION-O L5).
    /// The first add is f32(c)·dt, and on some landings that is one ulp off Studio's maxCorr. On filters/solid-touch-ended
    /// (residue 1, f14), ree's f64 shift rounds to Studio's 0.0452023409, but f32(c)·dt gives 0.0452023447. Adding
    /// f32(shift) instead fixes those landings and breaks as many joint and overlap rows at f1, because ree's f64 shift is
    /// only within about 1e-7 of Studio's float32 position stage.
    pub fn integrate_pose_from(&mut self, id: BodyId, origin: Vec3, position_dt: f32, dt: f32) {
        self.meta[id].last_pose_dt = position_dt;
        self.pos[id] = if self.next_generation && split_pose_on() {
            (origin + self.correction.linear[id] * position_dt) + self.velocity.linear[id] * position_dt
        } else { origin + (self.velocity.linear[id] + self.correction.linear[id]) * position_dt };
        let spin = self.velocity.spin[id];
        let scaled = (spin + self.correction.spin[id]) * dt;
        let mut turn = if self.next_generation && crate::world::gravity::turn_map_on() { series_turn(scaled) } else { Quat::from_scaled_axis(scaled) };
        if turn != Quat::IDENTITY {
            let mut momentum = self.momentum(id);
            // A settled turn already takes the small-turn branch inside the trapezoid.
            let mut settled_turn = false;
            // Whether a joint's correction turned the momentum (it is then carried back into the spin).
            let mut corrected = false;
            if self.meta[id].constrained && !self.meta[id].contact {
                if self.correction.spin[id] == Vec3::ZERO {
                    let deflection = self.inv_inertia[id] * spin.cross(momentum) * (0.5 * dt * dt);
                    if deflection.length_squared() > 1e-12 {
                        let corrections = if self.next_generation { 8 } else { 2 };
                        turn = if self.turn_dt > dt {
                            let whole = Quat::from_scaled_axis(spin * self.turn_dt);
                            scale_turn(trapezoidal_turn(spin, momentum, self.inv_inertia[id], self.turn_dt, whole, corrections), dt / self.turn_dt)
                        } else { trapezoidal_turn(spin, momentum, self.inv_inertia[id], dt, turn, corrections) };
                    }
                } else {
                    // In articulation-frames the pose correction rotates the already projected spin.
                    // Subtract the ordinary physical rotation, which conserves world momentum. Under NextGen `turn` is
                    // the series turn and `physical` the exact one, so the correction also carries the step's series
                    // shortfall, and a settled link takes the series once through it.
                    let physical = Quat::from_scaled_axis(spin * dt);
                    let correction = turn * physical.conjugate();
                    momentum = correction * momentum;
                    corrected = true;
                    // NextGen joints always write a correction, so this is every jointed link's turn. Explicit, it keeps
                    // L but not a·L. Free flight's gate: an isotropic body, or one spinning about a principal axis,
                    // keeps the explicit turn.
                    let local = self.local_inertia[id];
                    let isotropic = local == Mat3::from_diagonal(Vec3::splat(local.x_axis.x));
                    if self.next_generation && !isotropic && spin.cross(self.momentum(id)) != Vec3::ZERO
                        && let Some(settled) = crate::world::gravity::settled_turn(self.rot_mat[id], local, spin, dt)
                    {
                        turn = correction * settled;
                        settled_turn = true;
                    }
                }
            }
            if self.next_generation && !settled_turn { turn = small_turn(turn); }
            // With Studio's scaled moments and cofactor inverse (REE_NG_SCALED_INERTIA), I·J misses 1 by an ulp (0.99999988 on
            // a density-0.7 2-stud box), so carrying the spin through the momentum shrank it every substep. Studio keeps the
            // spin of an isotropic body, or of one turning only about a principal axis, and takes it through I and J once per
            // restart, never per substep (FLOAT-O); mover-props/vectorforce-relative-attachment1 kept Studio's f1 only so.
            // A free body, or a jointed one in contact, skips the joint block above, so its momentum is the untouched I·ω:
            // contact impulses are already in ω and the carry only ever added the gyroscopic part, which is exactly zero in
            // both kept cases. `spin × L == 0` is an exact test, so in practice the principal case only catches a spin
            // along a world axis that is also a body axis; a spin along an off-axis principal direction still takes the carry.
            let keeps_spin = !corrected && self.next_generation && crate::world::gravity::scaled_solver_inertia_on() && {
                let local = self.local_inertia[id];
                local == Mat3::from_diagonal(Vec3::splat(local.x_axis.x))
                    || (self.correction.spin[id] == Vec3::ZERO && spin.cross(momentum) == Vec3::ZERO)
            };
            self.rotate(id, turn);
            if !keeps_spin { self.velocity.spin[id] = self.inv_inertia[id] * momentum; }
        }
        self.place_shapes(id);
    }

    pub fn orientation(&mut self, id: BodyId, rotation: Quat) {
        self.rot[id] = rotation;
        let r = Mat3::from_quat(rotation);
        self.rot_mat[id] = r;
        self.inv_inertia[id] = r * self.local_inverse[id] * r.transpose();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rigid_physics_rank_decides_by_the_first_differing_key_then_the_later_made() {
        let rank = |solid, priority, size, serial| Rank { solid, priority, size, serial };
        // zz-probe/pin-order-size4 ml: a Massless 2x1x1 part after a unit cube.
        assert!(rank(true, 0, 1.0, 1).before(&rank(false, 0, 2.0, 2)));
        // pin-order-size prio: a RootPriority 1 unit cube before a 2x1x1 part.
        assert!(rank(true, 1, 1.0, 1).before(&rank(true, 0, 2.0, 2)));
        // axis2: a 2x1x1 part (face 2) before a 1.2-stud cube (1.44), made first or last.
        assert!(rank(true, 0, 2.0, 1).before(&rank(true, 0, 1.44, 2)));
        assert!(rank(true, 0, 2.0, 2).before(&rank(true, 0, 1.44, 1)));
        // Of two equal parts the later made, whatever their masses.
        assert!(rank(true, 0, 1.0, 2).before(&rank(true, 0, 1.0, 1)));
        assert!(!rank(true, 0, 1.0, 1).before(&rank(true, 0, 1.0, 2)));
        assert!(rank(true, 0, f32::NAN, 2).before(&rank(true, 0, 1.0, 1)));
    }

    #[test]
    fn rigid_physics_inertia_box_face_is_the_largest_face_of_the_inertia_box() {
        // A turned 2x1x1 box of mass 1.4: its own largest face.
        let mass = 1.4f32;
        let inertia = Mat3::from_diagonal(Vec3::new(2.0, 5.0, 5.0) * (mass / 12.0));
        let turn = Mat3::from_quat(Quat::from_euler(glam::EulerRot::XYZ, 0.3, -0.7, 1.1));
        assert!((inertia_box_face(inertia, mass) - 2.0).abs() < 1e-6);
        assert!((inertia_box_face(turn * inertia * turn.transpose(), mass) - 2.0).abs() < 1e-5);
        // zz-probe/pin-order-size3 asmA: two unit cubes (0.7 each) welded 1.5 apart along y. The inertia box is 1 x 1 x
        // sqrt(7.75), face 2.78, before a 1.5-stud cube's 2.25 as in Studio; the extent box's face would be 2.5.
        let cube = 0.7f32 * 2.0 / 12.0;
        let across = 2.0 * (cube + 0.7 * 0.75 * 0.75);
        let pair = Mat3::from_diagonal(Vec3::new(across, 2.0 * cube, across));
        assert!((inertia_box_face(pair, 1.4) - 7.75f32.sqrt()).abs() < 1e-5);
        assert!((inertia_box_face(turn * pair * turn.transpose(), 1.4) - 7.75f32.sqrt()).abs() < 1e-4);
    }

    #[test]
    fn rigid_physics_series_turn_falls_short_by_the_fifth_order_term() {
        // Roblox's trace of balls rolling at 13 and 14 rad/s on 60 Hz steps: each turn is (ω·dt)⁴/120 of itself short.
        for theta in [0.05f32, 0.2167, 0.2333, 0.2422, 0.2997653] {
            let turn = series_turn(Vec3::new(0.0, 0.0, -theta));
            let (axis, angle) = turn.to_axis_angle();
            assert!(axis.abs_diff_eq(Vec3::NEG_Z, 1e-6), "{axis:?}");
            let short = (theta - angle) / theta;
            let law = theta.powi(4) / 120.0;
            assert!((short - law).abs() <= 0.05 * law + 3e-7, "θ {theta}: short {short}, law {law}");
        }
        assert_eq!(series_turn(Vec3::ZERO), Quat::IDENTITY);
        // Above 0.3 rad per step the turn is exact (CORE-O's T13 at 0.300021712, CORE's controls to 0.48378).
        for theta in [0.3000218f32, 0.30274, 0.48378, 0.7741] {
            let v = Vec3::new(0.0, theta, 0.0);
            assert_eq!(series_turn(v), Quat::from_scaled_axis(v), "θ {theta}");
        }
    }

    #[test]
    fn rigid_physics_angular_impulse_uses_the_current_world_inertia() {
        let mut bodies = Bodies::default();
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        let inertia = Mat3::from_diagonal(Vec3::new(2.0, 3.0, 5.0));
        let id = bodies.add(world, &[part], Body { mass: 2.0, centre: Vec3::ZERO, inertia }, false);
        bodies.orientation(id, Quat::from_rotation_z(std::f32::consts::FRAC_PI_2));
        let spin = Vec3::new(2.0, -3.0, 4.0);
        let impulse = bodies.angular_impulse(id, spin);
        assert!(impulse.abs_diff_eq(Vec3::new(6.0, -6.0, 20.0), 0.00001));
        bodies.velocity.spin[id] = spin;
        assert_eq!(bodies.momentum(id), impulse);
    }

    #[test]
    fn rigid_physics_small_sphere_keeps_finite_angular_response() {
        // Studio 0.747 spring seed 173: the 0.2-stud Ice ball with an off-centre
        // attachment reached -3817.39111 rad/s around Y at PH1 in both native takes.
        let moment = 0.4 * 0.1_f32.powi(2) * (4.0 / 3.0 * std::f32::consts::PI * 0.1_f32.powi(3)) * 0.919;
        for scale in [moment, 1e-18, 1.0, 1e18] {
            let inertia = Mat3::from_diagonal(Vec3::splat(scale));
            let inverse = Bodies::inverse_inertia(1.0, inertia);
            assert!((inverse * (inertia * Vec3::Y)).abs_diff_eq(Vec3::Y, 2e-6));
            assert_eq!(Bodies::inverse_inertia(0.0, inertia), Mat3::ZERO);
        }
        for inertia in [Mat3::ZERO, Mat3::from_diagonal(Vec3::new(moment, 0.0, moment)), Mat3::NAN] {
            assert_eq!(Bodies::inverse_inertia(1.0, inertia), Mat3::ZERO);
        }
    }

    #[test]
    fn rigid_physics_joint_pose_correction_carries_projected_spin() {
        let mut bodies = Bodies::default();
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        let inertia = Mat3::from_diagonal(Vec3::splat(16.0 / 3.0));
        let id = bodies.add(world, &[part], Body { mass: 8.0, centre: Vec3::ZERO, inertia }, false);
        bodies.meta[id].constrained = true;
        // The parallel universal in two Studio 0.747 takes has adjacent samples at ticks 4 and 5.
        let first = Quat::from_xyzw(0.020854205, 0.014972163, -0.10257747, 0.9943937).normalize();
        let next = Quat::from_xyzw(0.029124992, 0.018326089, -0.12739718, 0.9912547).normalize();
        let before = Vec3::new(1.6206509, 1.5084229, 0.26097682);
        let expected = Vec3::new(1.6877705, 1.4202597, 0.31674507);
        let dt: f32 = 1.0 / 240.0;
        let blocked = Vec3::Y.cross(first * Vec3::Y).normalize();
        let projected = (before - blocked * before.dot(blocked)) * (-0.051295 * dt).exp();
        bodies.orientation(id, first);
        bodies.velocity.spin[id] = projected;
        bodies.correction.spin[id] = (next * first.conjugate()).normalize().to_scaled_axis() / dt - projected;
        bodies.integrate_pose(id, dt);
        assert!(bodies.rot[id].dot(next).abs() > 0.9999998);
        assert!(bodies.velocity.spin[id].abs_diff_eq(expected, 0.000003), "spin {:?}", bodies.velocity.spin[id]);
    }

    #[test]
    fn rigid_physics_fast_wedge_matches_the_next_native_pose_at_fixed_angular_momentum() {
        let mut bodies = Bodies::default();
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        let (volume, _, tensor) = crate::world::convex::mass_properties(crate::world::convex::Kind::Wedge, Vec3::new(0.5, 0.75, 0.1));
        let inertia = crate::world::convex::inertia_matrix(&tensor, 0.015 / volume);
        let id = bodies.add(world, &[part], Body { mass: 0.015, centre: Vec3::ZERO, inertia }, false);
        // Both Studio 0.747 seed-108 takes agree at f1 and f2. The torque is in world coordinates.
        let q1 = Quat::from_xyzw(-0.31192268, 0.2718215, 0.50904435, 0.7547789).normalize();
        bodies.orientation(id, q1);
        bodies.meta[id].constrained = true;
        bodies.velocity.spin[id] = Vec3::new(530.61945, -118.80778, 45.74881);
        let mut momentum = bodies.momentum(id);
        assert!(momentum.abs_diff_eq(Vec3::new(0.69967955, -0.08745993, 0.05830662), 0.000002));
        let dt: f32 = 1.0 / 240.0;
        let damping = (-0.051295 * dt).exp();
        let impulse = Vec3::new(24.0, -3.0, 2.0) * dt;
        for _ in 0..4 {
            momentum = momentum * damping + impulse;
            bodies.velocity.spin[id] = bodies.inv_inertia[id] * momentum;
            bodies.integrate_pose(id, dt);
            assert!(bodies.momentum(id).abs_diff_eq(momentum, 0.000002));
        }
        let q2 = Quat::from_xyzw(-0.40476647, 0.33313856, 0.46864334, 0.71102476).normalize();
        let spin2 = Vec3::new(833.83105, -171.39352, 104.19725);
        assert!(bodies.rot[id].angle_between(q2) < 0.002, "orientation {:?}", bodies.rot[id]);
        assert!(bodies.velocity.spin[id].distance(spin2) < 0.25, "angular velocity {:?}", bodies.velocity.spin[id]);
    }

    #[test]
    fn nextgen_jointed_link_keeps_its_long_axis_spin_under_a_pose_correction() {
        // stepping-motor-chain's link: 0.5 x 2 x 0.5, cross spin 30 rad/s. An explicit turn grew its long-axis spin
        // 5.85 % per 1/240 step; a symmetric top keeps it.
        let mut bodies = Bodies { next_generation: true, ..Bodies::default() };
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        let (side, long) = (4.25 / 12.0, 0.5 / 12.0);
        let id = bodies.add(world, &[part], Body { mass: 1.0, centre: Vec3::ZERO, inertia: Mat3::from_diagonal(Vec3::new(side, long, side)) }, false);
        bodies.meta[id].constrained = true;
        bodies.velocity.spin[id] = Vec3::new(30.0, 1e-3, 0.0);
        let dt: f32 = 1.0 / 240.0;
        for _ in 0..240 {
            // A correction about the long axis turns the body and its momentum together, so a·L stays.
            bodies.correction.spin[id] = bodies.rot[id] * Vec3::Y * 1e-6;
            bodies.integrate_pose(id, dt);
        }
        let axial = bodies.velocity.spin[id].dot(bodies.rot[id] * Vec3::Y);
        assert!((axial - 1e-3).abs() < 1e-5, "long-axis spin {axial}");
    }

    #[test]
    fn nextgen_free_tumbler_holds_its_world_momentum_under_scaled_inertia() {
        // REE_NG_SCALED_INERTIA's I·J misses 1 by an ulp, and a tumbler (spin × L ≠ 0) still carries its spin through the
        // momentum every substep. A free 1x2x4 density-0.7 brick at gravity 0, spun off its axes for 10 s at 240 Hz, must
        // drift in world |L| no more than twice as far as with the switch off, or stay within 1e-5 of it.
        let drift = |on: bool| {
            let job = crate::env_track::Job::new([("REE_NG_SCALED_INERTIA", Some(if on { "1" } else { "0" }))]).unwrap();
            let _entered = crate::env_track::enter(Some(job));
            let (size, density) = (Vec3::new(1.0, 2.0, 4.0), 0.7);
            let mass = size.x * size.y * size.z * density;
            let moments = if on {
                crate::world::gravity::scaled_inertia(Vec3::splat(1.0 / 6.0), size) * density
            } else {
                Vec3::new(size.y * size.y + size.z * size.z, size.x * size.x + size.z * size.z, size.x * size.x + size.y * size.y) / 12.0 * mass
            };
            let mut bodies = Bodies { next_generation: true, ..Bodies::default() };
            let world = InstanceId { index: 0, generation: 1 };
            let part = InstanceId { index: 1, generation: 1 };
            let id = bodies.add(world, &[part], Body { mass, centre: Vec3::ZERO, inertia: Mat3::from_diagonal(moments) }, false);
            bodies.velocity.spin[id] = Vec3::new(1.3, -2.1, 0.7);
            let start = bodies.momentum(id).length();
            let mut worst = 0.0_f32;
            for _ in 0..2400 {
                bodies.integrate_pose(id, 1.0 / 240.0);
                worst = worst.max((bodies.momentum(id).length() - start).abs() / start);
            }
            worst
        };
        let (on, off) = (drift(true), drift(false));
        eprintln!("free tumbler world |L| drift over 10 s: on {on:e}, off {off:e}");
        assert!(on <= 2.0 * off || on < 1e-5, "world |L| drift with scaled inertia {on:e}, without {off:e}");
    }

    #[test]
    fn rigid_physics_invalid_mass_has_no_active_or_static_collider() {
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        for mass in [0.0, -1.0, f32::NAN, f32::INFINITY] {
            let mut bodies = Bodies::default();
            let id = bodies.add(world, &[part], Body { mass, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, false);
            assert!(!bodies.live(id));
            assert_eq!(bodies.inv_mass[id], 0.0);
            assert!(bodies.awake.is_empty());
            assert!(bodies.meta[id].shapes.is_empty());
            assert_eq!(bodies.find(part), Some(id));
        }
    }

    #[test]
    fn rigid_physics_place_shapes_propagates_non_finite_components_like_compose() {
        let world = InstanceId { index: 0, generation: 1 };
        let part = InstanceId { index: 1, generation: 1 };
        let mut bodies = Bodies::default();
        let id = bodies.add(world, &[part], Body { mass: 1.0, centre: Vec3::new(1.0, 2.0, 3.0), inertia: Mat3::IDENTITY }, false);
        bodies.shapes.push(Collider {
            part,
            serial: part.index,
            entered: 0,
            collidable: true,
            can_touch: true,
            interested: false,
            body: id,
            shape: Shape::Ball { r: 1.0 },
            floor_geometry: FloorGeometry::Collider,
            local: Pose::IDENTITY,
            from_body: Pose { pos: Vec3::new(f32::NAN, 128.0, 12.0), rot: Mat3::IDENTITY },
            pose: Pose::IDENTITY,
            part_index: 0,
            centre: Vec3::ZERO,
            half: Vec3::ONE,
            group: 0,
            mask: u32::MAX,
            material: Material::from_properties([1.0, 0.3, 0.5, 1.0, 1.0, 0.0]),
        });
        bodies.meta[id].shapes = 0..1;
        bodies.place_shapes(id);
        let expected = Pose { pos: bodies.pos[id], rot: Mat3::from_quat(bodies.rot[id]) }.compose(bodies.shapes[0].from_body);
        assert!(bodies.shapes[0].pose.pos.x.is_nan() && expected.pos.x.is_nan());
        assert!(bodies.shapes[0].pose.pos.y.is_nan() && expected.pos.y.is_nan());
        assert!(bodies.shapes[0].pose.pos.z.is_nan() && expected.pos.z.is_nan());

        bodies.shapes[0].from_body = Pose::IDENTITY;
        bodies.orientation(id, Quat::from_xyzw(f32::NAN, 0.0, 0.0, 1.0));
        bodies.place_shapes(id);
        assert!(bodies.shapes[0].pose.pos.x.is_nan() && bodies.shapes[0].pose.pos.y.is_nan() && bodies.shapes[0].pose.pos.z.is_nan());
    }
}
