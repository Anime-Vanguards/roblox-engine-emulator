//! Connected components of awake bodies. Static anchors can support several independent islands.
use super::body::BodyId;

#[derive(Default)]
pub(super) struct Islands {
    parent: Vec<BodyId>,
    pub quiet: Vec<bool>,
}

impl Islands {
    pub fn begin(&mut self, count: usize, awake: &[BodyId]) {
        self.parent.resize(count, 0);
        self.quiet.resize(count, false);
        for &id in awake {
            self.activate(id);
        }
    }

    pub fn activate(&mut self, id: BodyId) {
        self.parent[id] = id;
        self.quiet[id] = true;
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
    }
}
