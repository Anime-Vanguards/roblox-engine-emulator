use glam::Vec3;
use super::{body::{Bodies, BodyId, Collider}, sleep::Sleep};

#[derive(Clone, Copy, Default, PartialEq)]
struct Bounds { lo: Vec3, hi: Vec3 }

impl Bounds {
    fn join(self, other: Self) -> Self { Self { lo: self.lo.min(other.lo), hi: self.hi.max(other.hi) } }
    fn overlaps(self, b: Self) -> bool { self.lo.cmple(b.hi).all() && b.lo.cmple(self.hi).all() }
    fn contains(self, b: Self) -> bool { self.lo.cmple(b.lo).all() && self.hi.cmpge(b.hi).all() }

    fn of(shape: &Collider) -> Self {
        let pose = shape.pose;
        let half = pose.rot.x_axis.abs() * shape.half.x + pose.rot.y_axis.abs() * shape.half.y + pose.rot.z_axis.abs() * shape.half.z;
        let centre = pose.pos + pose.rot * shape.centre;
        Self { lo: centre - half, hi: centre + half }
    }

    fn swept(self, moved: Vec3, pad: f32) -> Self {
        let pad = Vec3::splat(pad);
        Self { lo: self.lo + moved.min(Vec3::ZERO) - pad, hi: self.hi + moved.max(Vec3::ZERO) + pad }
    }
}

#[derive(Clone, Copy, PartialEq)]
struct Proxy { slot: usize, piece: usize, bounds: Bounds }

const LEAF: usize = usize::MAX;
struct Node { bounds: Bounds, left: usize, right: usize, piece: usize }

#[derive(Default)]
struct Tree {
    nodes: Vec<Node>,
    entries: Vec<Proxy>,
}

impl Tree {
    fn build(&mut self, entries: &mut [Proxy]) {
        entries.sort_unstable_by_key(|entry| (entry.slot, entry.piece));
        if self.entries == entries { return; }
        self.entries.clear();
        self.entries.extend_from_slice(entries);
        self.nodes.clear();
        if !entries.is_empty() { self.branch(entries); }
    }

    fn branch(&mut self, entries: &mut [Proxy]) -> usize {
        let index = self.nodes.len();
        let bounds = entries.iter().skip(1).fold(entries[0].bounds, |b, entry| b.join(entry.bounds));
        self.nodes.push(Node { bounds, left: LEAF, right: entries[0].slot, piece: entries[0].piece });
        if entries.len() > 1 {
            let extent = bounds.hi - bounds.lo;
            let axis = if extent.x >= extent.y && extent.x >= extent.z { 0 } else if extent.y >= extent.z { 1 } else { 2 };
            let middle = entries.len() / 2;
            let centre = |p: &Proxy| p.bounds.lo[axis] + p.bounds.hi[axis];
            entries.select_nth_unstable_by(middle, |a, b| centre(a).total_cmp(&centre(b)).then(a.slot.cmp(&b.slot)));
            let (left, right) = entries.split_at_mut(middle);
            self.nodes[index].left = self.branch(left);
            self.nodes[index].right = self.branch(right);
        }
        index
    }

    fn overlaps(&self, bounds: Bounds, mut found: impl FnMut(usize, usize)) {
        if !self.nodes.is_empty() { self.query(0, bounds, &mut found); }
    }

    fn query(&self, at: usize, bounds: Bounds, found: &mut impl FnMut(usize, usize)) {
        let node = &self.nodes[at];
        if !node.bounds.overlaps(bounds) { return; }
        if node.left == LEAF {
            found(node.right, node.piece);
        } else {
            self.query(node.left, bounds, found);
            self.query(node.right, bounds, found);
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub(super) struct Pair(pub usize, pub usize);

#[derive(Default)]
pub(super) struct Broad {
    fixed: Tree,
    static_shapes: Vec<usize>,
    resting: Tree,
    by_slot: Vec<usize>,
    active: Vec<Proxy>,
    swept: Vec<(u64, Bounds)>,
    epoch: u64,
    scratch: Vec<Proxy>,
    pub pairs: Vec<Pair>,
    pub wake: Vec<BodyId>,
}

impl Broad {
    pub fn topology(&mut self, bodies: &Bodies) {
        self.static_shapes.clear();
        self.active.clear();
        self.swept.clear();
        self.swept.resize(bodies.shapes.len(), (0, Bounds::default()));
        self.epoch = 1;
        self.by_slot.resize(bodies.by_part.len(), 0);
        for (index, shape) in bodies.shapes.iter().enumerate() {
            let slot = shape.part.index as usize;
            let first = bodies.part_shapes[shape.part_index].start;
            self.by_slot[slot] = first;
            if bodies.inv_mass[shape.body] == 0.0 { self.static_shapes.push(index); }
        }
        self.fixed_changed(bodies);
    }

    pub fn fixed_changed(&mut self, bodies: &Bodies) {
        self.scratch.clear();
        for &index in &self.static_shapes {
            let shape = &bodies.shapes[index];
            let slot = shape.part.index as usize;
            self.scratch.push(Proxy { slot, piece: index - self.by_slot[slot], bounds: Bounds::of(shape) });
        }
        self.fixed.build(&mut self.scratch);
    }

    pub fn sleeping_changed(&mut self, bodies: &Bodies, sleep: &Sleep) {
        self.scratch.clear();
        for (index, shape) in bodies.shapes.iter().enumerate() {
            if sleep.sleeping(shape.body) {
                self.scratch.push(Proxy { slot: shape.part.index as usize, piece: index - bodies.part_shapes[shape.part_index].start, bounds: Bounds::of(shape) });
            }
        }
        self.resting.build(&mut self.scratch);
    }

    pub fn wake_neighbours(&mut self, bodies: &Bodies, body: BodyId) {
        self.wake_at(bodies, bodies, body);
    }

    pub fn wake_at(&mut self, resting: &Bodies, scene: &Bodies, body: BodyId) {
        let m = &scene.meta[body];
        for shape in &scene.shapes[m.shapes.clone()] {
            let bounds = Bounds::of(shape).swept(Vec3::ZERO, 0.05);
            self.resting.overlaps(bounds, |slot, piece| {
                let other = &resting.shapes[self.by_slot[slot] + piece];
                if resting.meta[other.body].world == m.world && shape.allows(other) { self.wake.push(other.body); }
            });
        }
    }

    /// An impulse or positional correction can carry a shape beyond the free-flight sweep made at the frame boundary.
    pub fn escaped(&self, bodies: &Bodies, id: BodyId, h: f32, g: Vec3) -> bool {
        let delta = (bodies.velocity.linear[id] + g * h) * h;
        bodies.meta[id].shapes.clone().any(|i| {
            let (epoch, swept) = self.swept[i];
            epoch != self.epoch || !swept.contains(Bounds::of(&bodies.shapes[i]).swept(delta, 0.0))
        })
    }

    pub fn find(&mut self, bodies: &Bodies, dt: f32, margin: f32, gravity: Option<Vec3>) {
        let last = self.epoch;
        self.epoch += 1;
        for &id in &bodies.awake {
            let meta = &bodies.meta[id];
            if meta.held || meta.shapes.is_empty() { continue; }
            let (moved, spin) = match gravity {
                Some(g) => ((bodies.velocity.linear[id] + g * dt) * dt, bodies.velocity.spin[id]),
                None => (meta.predicted.moved, meta.predicted.omega),
            };
            let rotation = meta.radius * (spin.length() * dt).min(2.0);
            let margin = margin + rotation;
            for index in meta.shapes.clone() {
                let shape = &bodies.shapes[index];
                let bounds = Bounds::of(shape).swept(moved, margin);
                if self.swept[index].0 != last { self.active.push(Proxy { slot: index, piece: 0, bounds }); }
                self.swept[index] = (self.epoch, bounds);
            }
        }
        self.active.retain_mut(|proxy| {
            let (seen, bounds) = self.swept[proxy.slot];
            proxy.bounds = bounds;
            seen == self.epoch
        });
        // Repair the prior sweep order in place. A bulk teleport or a new scene falls back to n log n.
        let compare = |a: &Proxy, b: &Proxy| a.bounds.lo.x.total_cmp(&b.bounds.lo.x).then(a.slot.cmp(&b.slot));
        let mut budget = self.active.len().saturating_mul(4);
        for i in 1..self.active.len() {
            let mut j = i;
            while j > 0 && compare(&self.active[j], &self.active[j - 1]).is_lt() && budget > 0 {
                self.active.swap(j, j - 1);
                budget -= 1;
                j -= 1;
            }
            if budget == 0 { self.active.sort_unstable_by(compare); break; }
        }
        self.pairs.clear();
        self.wake.clear();
        let pairs = &mut self.pairs;
        let mut pair = |a: usize, b: usize| {
            let (sa, sb) = (&bodies.shapes[a], &bodies.shapes[b]);
            if sa.body == sb.body || bodies.meta[sa.body].world != bodies.meta[sb.body].world || !sa.allows(sb) { return false; }
            pairs.push(Pair(a.min(b), a.max(b)));
            true
        };
        for (i, a) in self.active.iter().enumerate() {
            self.fixed.overlaps(a.bounds, |slot, piece| { pair(a.slot, self.by_slot[slot] + piece); });
            self.resting.overlaps(a.bounds, |slot, piece| {
                let index = self.by_slot[slot] + piece;
                if pair(a.slot, index) { self.wake.push(bodies.shapes[index].body); }
            });
            for b in &self.active[i + 1..] {
                if b.bounds.lo.x > a.bounds.hi.x { break; }
                if a.bounds.overlaps(b.bounds) { pair(a.slot, b.slot); }
            }
        }
        self.pairs.sort_unstable();
    }
}
