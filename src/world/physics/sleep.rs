use glam::Vec3;
use crate::InstanceId;
use super::{body::{Bodies, BodyId}, island::Islands};

// Creator Hub, Physics / Sleep system. Angular thresholds measure rim speed in studs/s.
// Studio 0.747 sleep-speeds, a two-stud block on a frictionless plane: 0.32 stops, 0.329 keeps moving.
const LINEAR: f32 = 0.325;
const RIM: f32 = 0.42;
const ACCELERATION: f32 = 0.24;
// The control translating at 4 studs/s measured 0.5292–0.5333 simulated seconds to a stable plateau.
const QUIET_TIME: f32 = 127.0 / 240.0;
const NONE: usize = usize::MAX;

#[derive(Default)]
pub(super) struct Sleep {
    group: Vec<BodyId>,
    head: Vec<BodyId>,
    next: Vec<BodyId>,
    previous: Vec<BodyId>,
}

impl Sleep {
    pub fn reset(&mut self, count: usize) {
        self.group.clear();
        self.group.resize(count, NONE);
        self.head.resize(count, NONE);
        self.head.fill(NONE);
        self.next.resize(count, NONE);
    }

    pub fn sleeping(&self, id: BodyId) -> bool { self.group[id] != NONE }

    pub fn remap(&mut self, old: &Bodies, new: &mut Bodies) {
        std::mem::swap(&mut self.previous, &mut self.group);
        self.reset(new.pos.len());
        for &id in &new.awake {
            let Some(before) = old.find(new.meta[id].root) else { continue };
            let group = self.previous[before];
            if group == NONE { continue; }
            let Some(root) = new.find(old.meta[group].root) else { continue };
            self.group[id] = root;
            self.next[id] = self.head[root];
            self.head[root] = id;
            new.meta[id].quiet = old.meta[before].quiet;
        }
        new.awake.retain(|&id| !self.sleeping(id));
    }

    pub fn wake(&mut self, bodies: &mut Bodies, id: BodyId) -> bool {
        let root = self.group[id];
        bodies.meta[id].quiet = 0.0;
        if root == NONE { return false; }
        self.release(bodies, root, false);
        true
    }

    pub fn gravity_changed(&mut self, bodies: &mut Bodies, world: InstanceId) -> bool {
        let mut changed = false;
        for root in 0..self.head.len() {
            if self.head[root] != NONE && bodies.meta[root].world == world {
                // A rebalanced support can stay asleep on this same step (Studio sleep-writes).
                self.release(bodies, root, true);
                changed = true;
            }
        }
        changed
    }

    fn release(&mut self, bodies: &mut Bodies, root: BodyId, keep_quiet: bool) {
        let mut current = self.head[root];
        self.head[root] = NONE;
        while current != NONE {
            self.group[current] = NONE;
            bodies.meta[current].recheck = keep_quiet;
            if !keep_quiet { bodies.meta[current].quiet = 0.0; }
            bodies.meta[current].prepared = false;
            bodies.awake.push(current);
            current = self.next[current];
        }
    }

    pub fn finish(&mut self, bodies: &mut Bodies, islands: &mut Islands, dt: f32, gravity: Vec3) -> bool {
        for &id in &bodies.awake {
            let m = &mut bodies.meta[id];
            let (v, w) = (bodies.velocity.linear[id], bodies.velocity.spin[id]);
            let dv = (v - m.last_linear).length();
            let dw = (w - m.last_spin).length() * m.radius;
            let rest = !m.held && (m.contact || gravity == Vec3::ZERO) && v.length_squared() < LINEAR * LINEAR
                && w.length() * m.radius < RIM && dv < ACCELERATION * dt && dw < ACCELERATION * dt;
            m.quiet = if rest { m.quiet + dt } else { 0.0 };
            let root = islands.root(id);
            islands.quiet[root] &= m.quiet >= QUIET_TIME;
        }
        let mut changed = false;
        for &id in &bodies.awake {
            let root = islands.root(id);
            if islands.quiet[root] {
                self.group[id] = root;
                self.next[id] = self.head[root];
                self.head[root] = id;
                bodies.velocity.linear[id] = Vec3::ZERO;
                bodies.velocity.spin[id] = Vec3::ZERO;
                changed = true;
            }
        }
        changed
    }
}
