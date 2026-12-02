use super::poly::Placed;
use super::{ContactPoint, Manifold};
use glam::{DVec2, DVec3, Vec3};

pub(super) fn flipped(hit: bool, out: &mut Manifold) -> bool {
    if hit {
        out.normal = -out.normal;
    }
    hit
}

pub(super) fn feature_id(a: u32, b: u32) -> u32 {
    a.wrapping_mul(0x9e37_79b1).rotate_left(13) ^ b.wrapping_mul(0x85eb_ca77)
}

#[derive(Clone, Copy, Default)]
struct Candidate {
    pos: DVec3,
    depth: f64,
    id: u32,
}

struct Candidates {
    points: [Candidate; 9],
    len: usize,
    eps: f64,
    margin: f64,
}

impl Candidates {
    fn add(&mut self, pos: DVec3, depth: f64, id: u32) {
        if depth < -self.margin - self.eps {
            return;
        }
        let point = Candidate { pos, depth, id };
        for p in &mut self.points[..self.len] {
            if p.pos.distance_squared(pos) <= self.eps * self.eps {
                if id < p.id {
                    *p = point;
                }
                return;
            }
        }
        self.points[self.len] = point;
        self.len += 1;
        if self.len == self.points.len() {
            self.reduce();
        }
    }

    fn reduce(&mut self) {
        if self.len <= 4 {
            return;
        }
        let deepest = (0..self.len).max_by(|&a, &b| self.points[a].depth.total_cmp(&self.points[b].depth)).unwrap();
        let mut best = [0; 4];
        let mut area = -1.0;
        for i in 0..self.len - 2 {
            if i == deepest {
                continue;
            }
            for j in i + 1..self.len - 1 {
                if j == deepest {
                    continue;
                }
                for k in j + 1..self.len {
                    if k == deepest {
                        continue;
                    }
                    let [a, b, c, d] = [deepest, i, j, k].map(|q| self.points[q].pos);
                    // The largest cross product pairs the two diagonals of the quadrilateral.
                    let measure =
                        (a - b).cross(c - d).length_squared().max((a - c).cross(b - d).length_squared()).max((a - d).cross(b - c).length_squared());
                    if measure > area {
                        area = measure;
                        best = [deepest, i, j, k];
                    }
                }
            }
        }
        let keep = best.map(|i| self.points[i]);
        self.points[..4].copy_from_slice(&keep);
        self.len = 4;
    }

    fn write(mut self, n: DVec3, origin: Vec3, out: &mut Manifold) -> bool {
        self.reduce();
        self.points[..self.len].sort_unstable_by_key(|p| p.id);
        for (dst, p) in out.points.iter_mut().zip(&self.points[..self.len]) {
            *dst = ContactPoint { pos: (origin.as_dvec3() + p.pos).as_vec3(), depth: p.depth as f32, id: p.id };
        }
        out.normal = n.as_vec3();
        out.len = self.len as u8;
        self.len > 0
    }
}

#[derive(Clone, Copy)]
pub(super) enum Patch<'a> {
    Face(Placed<'a>, usize),
    Disk { center: DVec3, axis: DVec3, tangent: DVec3, r: f64, id: u32 },
    Line { ends: [DVec3; 2], ids: [u32; 2], id: u32 },
    Point(DVec3, u32),
}

impl Patch<'_> {
    fn len(self) -> usize {
        match self {
            Self::Face(p, i) => p.indices(i).len(),
            Self::Line { .. } => 2,
            Self::Point(..) => 1,
            Self::Disk { .. } => 0,
        }
    }
    fn vertex(self, i: usize) -> (DVec3, u32) {
        match self {
            Self::Face(p, f) => {
                let ix = p.indices(f)[i];
                (p.vertex(ix), p.vertex_id(ix))
            }
            Self::Line { ends, ids, .. } => (ends[i], ids[i]),
            Self::Point(p, id) => (p, id),
            _ => unreachable!(),
        }
    }
    pub(super) fn base_id(self) -> u32 {
        match self {
            Self::Face(p, i) => p.face_id(i),
            Self::Disk { id, .. } | Self::Line { id, .. } | Self::Point(_, id) => id,
        }
    }
    fn plane(self, n: DVec3) -> (DVec3, DVec3) {
        match self {
            Self::Face(p, i) => (p.vertex(p.indices(i)[0]), p.normal(i)),
            Self::Disk { center, axis, .. } => (center, axis),
            Self::Line { ends, .. } => {
                let e = (ends[1] - ends[0]).normalize();
                (ends[0], n - e * n.dot(e))
            }
            Self::Point(p, _) => (p, n),
        }
    }
    fn edge_id(self, i: usize) -> u32 {
        match self {
            Self::Line { id, .. } => id,
            Self::Face(p, f) => {
                let ids = p.indices(f);
                p.edge_id(ids[i], ids[(i + 1) % ids.len()])
            }
            _ => unreachable!(),
        }
    }
}

/// Project the incident features onto the contact plane, then lift each intersection back to both surfaces.
struct Plane {
    n: DVec3,
    u: DVec3,
    v: DVec3,
    eps: f64,
}

impl Plane {
    fn flat(&self, p: DVec3) -> DVec2 {
        DVec2::new(self.u.dot(p), self.v.dot(p))
    }
    fn lift(&self, q: DVec2, patch: Patch<'_>) -> DVec3 {
        let p = self.u * q.x + self.v * q.y;
        let (start, normal) = patch.plane(self.n);
        p + self.n * (normal.dot(start - p) / normal.dot(self.n))
    }
    fn classify(&self, patch: Patch<'_>, q: DVec2) -> Option<u32> {
        if let Patch::Disk { center, r, id, .. } = patch {
            let d = q.distance(self.flat(center));
            return (d <= r + self.eps).then_some(if (d - r).abs() <= self.eps { id + 8 } else { id });
        }
        let count = patch.len();
        for i in 0..count {
            let (p, id) = patch.vertex(i);
            if q.distance_squared(self.flat(p)) <= self.eps * self.eps {
                return Some(id);
            }
        }
        if count == 1 {
            return None;
        }
        let orientation = if patch.plane(self.n).1.dot(self.n) >= 0.0 { 1.0 } else { -1.0 };
        let mut boundary = None;
        for i in 0..(if count == 2 { 1 } else { count }) {
            let a = self.flat(patch.vertex(i).0);
            let e = self.flat(patch.vertex((i + 1) % count).0) - a;
            let length = e.length();
            let cross = orientation * e.perp_dot(q - a);
            if count > 2 && cross < -self.eps * length {
                return None;
            }
            if cross.abs() <= self.eps * length && (q - a).dot(e) >= -self.eps * length && (q - a - e).dot(e) <= self.eps * length {
                boundary = Some(patch.edge_id(i));
            }
        }
        if count == 2 { boundary } else { Some(boundary.unwrap_or(patch.base_id())) }
    }
}

/// A box completely inside the tangential extent of the reference face cannot cross any clipping edge.
fn contains_projection(reference: Patch<'_>, incident: Patch<'_>, n: DVec3, eps: f64) -> bool {
    let (Patch::Face(a, face), Patch::Face(b, _)) = (reference, incident) else { return false };
    let (super::Shape::Box { half: ha }, super::Shape::Box { half: hb }) = (a.shape, b.shape) else { return false };
    let axis = face / 2;
    if a.rot.col(axis).cross(n).length_squared() > 1e-26 {
        return false;
    }
    let delta = b.center - a.center;
    let local = a.rot.transpose() * delta;
    let radius = hb.as_dvec3().length() + 4.0 * eps + 4e-13 * delta.length();
    let j = (axis + 1) % 3;
    let k = (axis + 2) % 3;
    local[j].abs() + radius < f64::from(ha[j]) && local[k].abs() + radius < f64::from(ha[k])
}

pub(super) fn clip(a: Patch<'_>, b: Patch<'_>, n: DVec3, origin: Vec3, margin: f64, eps: f64, out: &mut Manifold) -> bool {
    let u = n.any_orthonormal_vector();
    let plane = Plane { n, u, v: n.cross(u), eps };
    let mut candidates = Candidates { points: [Candidate::default(); 9], len: 0, eps, margin };
    let mut emit = |q: DVec2, ia: u32, ib: u32, branch: u32| {
        let pa = plane.lift(q, a);
        let pb = plane.lift(q, b);
        candidates.add((pa + pb) * 0.5, n.dot(pa - pb), feature_id(ia, ib) ^ branch.wrapping_mul(0x27d4_eb2d));
    };
    for (reference, incident, reverse) in [(a, b, false), (b, a, true)] {
        if contains_projection(reference, incident, n, eps) {
            let face = reference.base_id();
            for i in 0..incident.len() {
                let (point, id) = incident.vertex(i);
                if reverse { emit(plane.flat(point), id, face, 0); } else { emit(plane.flat(point), face, id, 0); }
            }
            return candidates.write(n, origin, out);
        }
    }
    for (p, other, reverse) in [(a, b, false), (b, a, true)] {
        let mut submit = |q, id, branch| {
            if let Some(other_id) = plane.classify(other, q) {
                if reverse {
                    emit(q, other_id, id, if branch != 0 { branch + 32 } else { 0 });
                } else {
                    emit(q, id, other_id, branch);
                }
            }
        };
        for i in 0..p.len() {
            let (v, id) = p.vertex(i);
            submit(plane.flat(v), id, 0);
        }
        if let Patch::Disk { center, axis, tangent, r, id } = p {
            let c = plane.flat(center);
            for (i, d) in [tangent, -tangent, axis.cross(tangent), -axis.cross(tangent)].into_iter().enumerate() {
                submit(c + plane.flat(d) * r, id + 8, i as u32 + 1);
            }
            if other.len() >= 2 {
                let count = other.len();
                let edges = if count == 2 { 1 } else { count };
                for i in 0..edges {
                    let start = plane.flat(other.vertex(i).0);
                    let end = plane.flat(other.vertex((i + 1) % count).0);
                    let e = end - start;
                    let len = e.length();
                    if len <= eps {
                        continue;
                    }
                    let axis = e / len;
                    let along = (c - start).dot(axis);
                    let foot = start + axis * along;
                    let delta = r * r - foot.distance_squared(c);
                    if delta < -eps * (2.0 * r + eps) {
                        continue;
                    }
                    let span = delta.max(0.0).sqrt();
                    for (branch, t) in [(5, along - span), (6, along + span)] {
                        if t >= -eps && t <= len + eps {
                            submit(start + axis * t.clamp(0.0, len), id + 8, branch);
                        }
                    }
                    // A circular segment can contain no cardinal point. Keep its extremum as well as both chord ends.
                    if let Some(d) = (foot - c).try_normalize() {
                        submit(c + d * r, id + 8, 7 + i as u32);
                    }
                }
            }
        }
    }
    if let (Patch::Disk { center: ca, r: ra, id: ia, .. }, Patch::Disk { center: cb, r: rb, id: ib, .. }) = (a, b) {
        let ca = plane.flat(ca);
        let cb = plane.flat(cb);
        let d = cb - ca;
        let len = d.length();
        if len > eps && len <= ra + rb + eps && len + ra.min(rb) + eps >= ra.max(rb) {
            let t = 0.5 * (len + (ra - rb) * (ra + rb) / len);
            let h = (ra * ra - t * t).max(0.0).sqrt();
            let u = d / len;
            let mid = ca + u * t;
            emit(mid + u.perp() * h, ia + 8, ib + 8, 20);
            emit(mid - u.perp() * h, ia + 8, ib + 8, 21);
            for (p, ix) in [(ca + u * ra, 22), (cb - u * rb, 23)] {
                if let (Some(aid), Some(bid)) = (plane.classify(a, p), plane.classify(b, p)) {
                    emit(p, aid, bid, ix);
                }
            }
        }
    } else if a.len() >= 2 && b.len() >= 2 {
        let na = a.len();
        let nb = b.len();
        for i in 0..if na == 2 { 1 } else { na } {
            let p = plane.flat(a.vertex(i).0);
            let r = plane.flat(a.vertex((i + 1) % na).0) - p;
            for j in 0..if nb == 2 { 1 } else { nb } {
                let q = plane.flat(b.vertex(j).0);
                let s = plane.flat(b.vertex((j + 1) % nb).0) - q;
                let det = r.perp_dot(s);
                if det.abs() <= 1e-14 * r.length() * s.length() {
                    continue;
                }
                let t = (q - p).perp_dot(s) / det;
                let v = (q - p).perp_dot(r) / det;
                if t > 0.0 && t < 1.0 && v > 0.0 && v < 1.0 {
                    emit(p + r * t, a.edge_id(i), b.edge_id(j), 0);
                }
            }
        }
    }
    candidates.write(n, origin, out)
}

pub(super) fn single(origin: Vec3, normal: DVec3, point: DVec3, depth: f64, id: u32, out: &mut Manifold) -> bool {
    out.normal = normal.as_vec3();
    out.points[0] = ContactPoint { pos: (origin.as_dvec3() + point).as_vec3(), depth: depth as f32, id };
    out.len = 1;
    true
}

pub(super) fn poly_patch<'a>(p: Placed<'a>, n: DVec3, eps: f64) -> Patch<'a> {
    let face_index = p.best_face(n);
    if p.normal(face_index).cross(n).length_squared() < 1e-18 {
        return Patch::Face(p, face_index);
    }
    let h = p.support(n).dot(n);
    let extreme = |v: DVec3| (h - v.dot(n)).abs() <= eps;
    for &(i, j) in p.edges() {
        let ends = [p.vertex(i), p.vertex(j)];
        if extreme(ends[0]) && extreme(ends[1]) {
            return Patch::Line { ends, ids: [p.vertex_id(i), p.vertex_id(j)], id: p.edge_id(i, j) };
        }
    }
    let i = (0..p.count() as u32).max_by(|&a, &b| p.vertex(a).dot(n).total_cmp(&p.vertex(b).dot(n))).unwrap();
    Patch::Point(p.vertex(i), p.vertex_id(i))
}
