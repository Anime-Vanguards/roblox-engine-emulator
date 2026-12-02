//! Connected components of awake bodies. Static anchors can support several independent islands.
use super::body::BodyId;

#[derive(Default)]
pub(super) struct Islands {
    parent: Vec<BodyId>,
    pub quiet: Vec<bool>,
    pub stride: Vec<usize>,
    pub rate_change: Vec<Option<super::rows::RateChange>>,
}

impl Islands {
    pub fn begin(&mut self, count: usize, awake: &[BodyId]) {
        self.parent.resize(count, 0);
        self.quiet.resize(count, false);
        self.stride.resize(count, 4);
        self.rate_change.resize(count, None);
        for &id in awake {
            self.activate(id);
        }
    }

    pub fn activate(&mut self, id: BodyId) {
        self.parent[id] = id;
        self.quiet[id] = true;
        self.stride[id] = 4;
        self.rate_change[id] = None;
    }

    pub fn root(&mut self, mut id: BodyId) -> BodyId {
        while self.parent[id] != id {
            self.parent[id] = self.parent[self.parent[id]];
            id = self.parent[id];
        }
        id
    }

    pub fn join(&mut self, a: BodyId, b: BodyId) {
        let (a, b) = (self.root(a), self.root(b));
        self.parent[a.max(b)] = a.min(b);
        self.stride[a.min(b)] = self.stride[a].min(self.stride[b]);
    }
}
