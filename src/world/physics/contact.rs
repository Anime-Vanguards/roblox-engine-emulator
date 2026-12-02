use glam::Vec3;
use super::{body::Bodies, broad::Pair};

#[derive(Clone, Copy)]
pub(super) struct Material {
    friction: f32,
    elasticity: f32,
    fw: f32,
    ew: f32,
}
impl Material {
    pub fn from_properties(p: [f32; 6]) -> Self {
        Self { friction: p[1], elasticity: p[2], fw: p[3], ew: p[4] }
    }

    pub fn combine(self, b: Self) -> (f32, f32) {
        let mix = |x: f32, wx: f32, y: f32, wy: f32| {
            let weight = wx + wy;
            if weight > 0.0 { (wx * x + wy * y) / weight } else { 0.0 }
        };
        // Studio 0.747 material grid: 150 coefficient/weight pairs, including two zero weights.
        (mix(self.friction, self.fw, b.friction, b.fw), mix(self.elasticity, self.ew, b.elasticity, b.ew))
    }
}

#[derive(Clone, Copy, Default)]
pub(super) struct Impulse {
    pub feature: u32,
    pub normal: f32,
    pub tangent: Vec3,
}

#[derive(Clone, Copy, Default)]
pub(super) struct Cache {
    pub normal: Vec3,
    pub points: [Impulse; 4],
    pub len: usize,
}

impl Cache {
    pub fn impulse(&self, feature: u32, normal: Vec3) -> Impulse {
        if self.normal.dot(normal) >= 0.9 {
            for p in &self.points[..self.len] {
                if p.feature == feature { return *p; }
            }
        }
        Impulse { feature, ..Default::default() }
    }
}

#[derive(Default)]
pub(super) struct Contacts {
    pub current: Vec<(Pair, Cache)>,
    previous: Vec<(Pair, Cache)>,
    remapped: Vec<usize>,
}

impl Contacts {
    pub fn pairs(&mut self, pairs: &[Pair]) {
        if pairs.len() == self.current.len() && pairs.iter().zip(&self.current).all(|(p, (c, _))| *p == *c) {
            return;
        }
        std::mem::swap(&mut self.current, &mut self.previous);
        self.current.clear();
        self.current.reserve(pairs.len());
        let mut i = 0;
        let prev_len = self.previous.len();
        for &pair in pairs {
            while i < prev_len && self.previous[i].0 < pair { i += 1; }
            let cache = if i < prev_len && self.previous[i].0 == pair {
                self.previous[i].1
            } else {
                Cache::default()
            };
            self.current.push((pair, cache));
        }
    }

    pub fn clear(&mut self) {
        self.current.clear();
        self.previous.clear();
    }

    pub fn discard_reframed(&mut self, bodies: &Bodies) {
        self.current.retain(|(pair, _)| !bodies.meta[bodies.shapes[pair.0].body].reframe && !bodies.meta[bodies.shapes[pair.1].body].reframe);
        self.previous.clear();
    }

    /// Adding an unrelated assembly can renumber the dense colliders supporting a warm stack.
    pub fn remap(&mut self, old: &Bodies, new: &Bodies) {
        self.previous.clear();
        if self.current.is_empty() { return; }
        self.remapped.clear();
        self.remapped.resize(old.shapes.len(), usize::MAX);
        for (id, m) in old.meta.iter().enumerate() {
            if !old.same_assembly(id, new) { continue; }
            for index in m.parts.clone() {
                let Some((_, _, part)) = new.slot(old.parts[index]) else { continue };
                let (before, after) = (&old.part_shapes[index], &new.part_shapes[part]);
                if before.len() != after.len() { continue; }
                for (a, b) in before.clone().zip(after.clone()) { self.remapped[a] = b; }
            }
        }
        self.current.retain_mut(|(pair, _)| {
            let (a, b) = (self.remapped[pair.0], self.remapped[pair.1]);
            if a >= b || b == usize::MAX { return false; }
            *pair = Pair(a, b);
            true
        });
        self.current.sort_unstable_by_key(|(pair, _)| *pair);
    }
}
