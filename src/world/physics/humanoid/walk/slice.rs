//! A pair in one part of a crowd can change the next tick's contacts.
//! Keep gathering and integrating at the normal cadence. Between those
//! operations take only motors whose current sensor columns are clear.
use super::{Bodies, Bounds, Controllers, Frame, H, Physics, Rig, State, Step, Walk, climb, floor, motion, record_control, torque};
use crate::world::physics::collide::Pose;
use glam::Vec3;

#[derive(Default)]
pub(in crate::world::physics::humanoid) struct Slices {
    columns: Vec<Column>,
    blocked: Vec<bool>,
    pub(super) selected: Vec<(usize, Walk)>,
    goals: Vec<Vec3>,
    #[cfg(test)]
    pub(in crate::world::physics::humanoid) count: usize,
}

struct Column {
    index: usize,
    bounds: Bounds,
}

impl Column {
    // All geometry and any floor rays of this rig fit in the horizontal
    // projection. Test both directions: another rig can stand on this one.
    fn new(index: usize, r: &Rig, b: &Bodies) -> Option<Self> {
        let d = r.drive;
        let (_, i, part) = b.slot(d.root)?;
        if !super::eligible_body(b, i, r) || !matches!(d.state, super::RUNNING | super::super::JUMPING | super::super::FREEFALL | super::super::LANDED) {
            return None;
        }
        let pose = Pose { pos: b.pos[i], rot: b.rot_mat[i] };
        let root = pose.compose(b.part_pose[part]);
        let radius = floor::Footprint::radius(d.size * 0.5).max(climb::reach(d.is_r15, true));
        let hull = Bounds::walker_column(b, i, pose)?;
        let bounds = hull.join(Bounds { lo: root.pos - Vec3::splat(radius), hi: root.pos + Vec3::splat(radius) });
        Some(Self { index, bounds })
    }
}

impl Slices {
    fn separate(&mut self, b: &Bodies, rigs: &[Rig]) -> Option<()> {
        self.columns.clear();
        self.blocked.clear();
        self.blocked.resize(rigs.len(), false);
        for (index, r) in rigs.iter().enumerate() { self.columns.push(Column::new(index, r, b)?); }
        self.columns.sort_unstable_by(|a, b| a.bounds.lo.x.total_cmp(&b.bounds.lo.x));
        for (index, a) in self.columns.iter().enumerate() {
            for b in &self.columns[index + 1..] {
                if b.bounds.lo.x > a.bounds.hi.x { break; }
                if a.bounds.lo.z <= b.bounds.hi.z && b.bounds.lo.z <= a.bounds.hi.z {
                    self.blocked[a.index] = true;
                    self.blocked[b.index] = true;
                }
            }
        }
        Some(())
    }

    fn solve(&mut self, step: &Step<'_>, packed: bool) {
        let inverse = |w: &Walk| step.b.inv_inertia[w.body];
        let mut start = 0;
        if packed {
            for group in self.selected.as_chunks_mut::<4>().0 {
                let spins = super::angular::torques(group.each_ref().map(|(_, w)| inverse(w)),
                    group.each_ref().map(|(_, w)| w.spin), std::array::from_fn(|i| self.goals[start + i]));
                for ((_, w), spin) in group.iter_mut().zip(spins) { w.spin = spin; }
                start += 4;
            }
        }
        for ((_, w), goal) in self.selected[start..].iter_mut().zip(&self.goals[start..]) {
            w.spin = torque(w.spin, inverse(w), *goal);
        }
        self.selected.retain(|(_, w)| w.spin.is_finite() && w.linear.is_finite());
    }

    pub(super) fn finish(&mut self, b: &mut Bodies, rigs: &mut [Rig], number: u64, check: bool) {
        for (index, w) in self.selected.drain(..) {
            let i = w.body;
            let r = &mut rigs[index];
            if check {
                assert_eq!(b.velocity.linear[i].to_array().map(f32::to_bits), w.linear.to_array().map(f32::to_bits), "slice linear {i} frame {number}");
                assert_eq!(b.velocity.spin[i].to_array().map(f32::to_bits), w.spin.to_array().map(f32::to_bits), "slice spin {i} frame {number}");
                assert_eq!(r.support_speed.map(f32::to_bits), Some(w.support.to_bits()));
                continue;
            }
            record_control(r, &w, number);
            b.meta[i].held = false;
            b.meta[i].constrained = true;
            b.meta[i].support = Some(w.floor);
            b.meta[w.floor].constrained = true;
            b.velocity.linear[i] = w.linear;
            b.velocity.spin[i] = w.spin;
        }
    }
}

pub(in crate::world::physics) fn stage(scene: &mut Physics, state: &State, frame: Frame<'_>) {
    let Some(handle) = &state.humanoids.control else { return };
    if frame.air.is_some() || !scene.sources.only_source() || !scene.bodies.drive_samples.is_empty() { return; }
    let mut controls = handle.borrow_mut();
    let Controllers { rigs, steady, translation, walkers: batch, activity, .. } = &mut *controls;
    if !batch.enabled || batch.pending || steady.ordinary_rows() || translation.enabled || !batch.per_slice { return; }
    let b = &mut scene.bodies;
    if rigs.len() != b.awake.len() || rigs.len() != activity.awake.len() || rigs.is_empty() { return; }
    // Two controllers can share one welded assembly. Then the counts
    // above could hide a moving prop that is missing from the columns.
    if b.awake.iter().any(|&i| activity.only_rider(i).is_none()) { return; }
    // A row can wake its support and force a second gather before solving.
    // Leave that case entirely to the ordinary step.
    if b.meta.iter().any(|m| m.valid && !m.anchored && !m.prepared) { return; }
    let slices = &mut batch.slices;
    if slices.separate(b, rigs).is_none() { return; }
    let step = Step { state, b, frame, decay: motion::turn_decay(H) };
    let slice = frame.schedule.slice;
    slices.goals.clear();
    for (index, r) in rigs.iter().enumerate() {
        if slices.blocked[index] || r.material_frame != Some(state.sched.frame)
            || r.touchdown_brake || r.walk_plane.is_some() { continue; }
        let Some(i) = r.binding.body else { continue };
        let m = &b.meta[i];
        if !m.near || m.pair_epoch == b.pair_epoch || m.contact || m.through != slice
            || m.clock().starting(frame.schedule.first + slice) != Some(1) { continue; }
        let Some(mut runner) = step.prepare(index, r) else { continue };
        let Some(goal) = step.targets::<true>(&mut runner, slice) else { continue };
        if !scene.broad.isolated(runner.region, runner.platform) { continue; }
        slices.selected.push((index, runner.motion));
        slices.goals.push(goal);
    }
    slices.solve(&step, batch.packed);
    for (index, w) in &slices.selected {
        if !batch.check { b.meta[w.body].held = true; }
        if let Some(stats) = &mut batch.stats && !std::mem::replace(&mut stats.seen[*index], true) { stats.direct += 1; }
    }
    #[cfg(test)]
    { slices.count += slices.selected.len(); }
    batch.direct_ticks += slices.selected.len();
}
