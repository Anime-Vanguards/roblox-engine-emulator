use std::cmp::Reverse;
use glam::Vec3;
use rayon::prelude::*;
use super::{body::{Bodies, Velocities}, collide::{Manifold, collide}, contact::{Cache, Contacts, Impulse}, island::Islands, rows::{Jacobian, Row}};

// The contact shell and PGS sweep count are solver parameters. Separated points enforce a non-crossing velocity.
pub(super) const MARGIN: f32 = 0.0;
// Studio 0.747: overlaps from 0.001 to 8 studs resolve to min(initial depth, 0.05) at zero gravity.
const SLOP: f32 = 0.05;
// Studio 0.747 overlap: over starting depths of 0.1–8 studs, one recovery retains 0.335 of the excess.
const RECOVERY: f32 = 1.0 - 0.335;
const SWEEPS: usize = 12;
const POSITION_SWEEPS: usize = 4;
// Studio 0.747 rebound-threshold: at four elasticities a ball against a face rebounds at 1.000, never at 0.999 studs/s.
const BOUNCE_SPEED: f32 = 1.0;

fn contact_speed(closing: f32, gravity_step: f32, elasticity: f32, new_impact: bool) -> f32 {
    // Studio 0.747 rebound-cutoff and seed/ball-drop: a centered contact retains 0.001 of the
    // incoming speed after gravity. The elastic impulse uses the speed before the gravity update.
    let before = closing - gravity_step;
    let residual = 0.001 * closing.min(0.0);
    if new_impact && before <= -BOUNCE_SPEED { residual - 0.999 * elasticity * before } else { residual }
}

pub(super) struct Equation {
    row: Row,
    response: [Jacobian; 2],
    mass: f32,
}

impl Equation {
    pub fn new(row: Row, bodies: &Bodies) -> Self {
        let response = std::array::from_fn(|i| {
            let id = row.bodies[i];
            Jacobian { linear: row.jacobian[i].linear * bodies.inv_mass[id], angular: bodies.inv_inertia[id] * row.jacobian[i].angular }
        });
        let mut denominator = 0.0;
        for (j, r) in row.jacobian.iter().zip(&response) { denominator += j.linear.dot(r.linear) + j.angular.dot(r.angular); }
        Self { row, response, mass: if denominator > 0.0 { denominator.recip() } else { 0.0 } }
    }

    #[inline]
    fn speed(&self, velocity: &Velocities) -> f32 {
        let [a, b] = self.row.bodies;
        let [ja, jb] = &self.row.jacobian;
        ja.linear.dot(velocity.linear[a]) + ja.angular.dot(velocity.spin[a]) + jb.linear.dot(velocity.linear[b]) + jb.angular.dot(velocity.spin[b])
    }

    #[inline]
    fn apply(&self, delta: f32, velocity: &mut Velocities) {
        let [a, b] = self.row.bodies;
        let [ra, rb] = &self.response;
        velocity.linear[a] += ra.linear * delta;
        velocity.spin[a] += ra.angular * delta;
        velocity.linear[b] += rb.linear * delta;
        velocity.spin[b] += rb.angular * delta;
    }

    #[inline]
    fn set(&mut self, impulse: f32, velocity: &mut Velocities) {
        let delta = impulse - self.row.impulse;
        self.row.impulse = impulse;
        self.apply(delta, velocity);
    }

    #[inline]
    fn trial(&self, velocity: &Velocities) -> f32 {
        self.row.impulse + (self.row.target - self.speed(velocity)) * self.mass
    }

    #[inline]
    pub fn solve(&mut self, velocity: &mut Velocities) {
        self.set(self.trial(velocity).clamp(self.row.min_impulse, self.row.max_impulse), velocity);
    }
}

struct ContactRow {
    normal: Equation,
    tangent: [Equation; 2],
    friction: f32,
    bias: f32,
    correction: f32,
    pair: usize,
    point: usize,
}

#[derive(Default)]
struct Equations {
    rows: Vec<ContactRow>,
    external: Vec<(usize, Equation)>,
}

#[derive(Default)]
pub(super) struct Solver {
    equations: Equations,
    parallel: Parallel,
}

impl Solver {
    pub fn step(&mut self, bodies: &mut Bodies, contacts: &mut Contacts, islands: &mut Islands, rows: &mut [Row], dt: f32, gravity_step: Vec3) {
        self.equations.rows.clear();
        self.equations.external.clear();
        for (index, row) in rows.iter_mut().enumerate() {
            let [a, b] = row.bodies;
            if bodies.meta[a].world != bodies.meta[b].world || bodies.meta[a].held || bodies.meta[b].held
                || !bodies.meta[a].prepared && !bodies.meta[b].prepared
                || (bodies.inv_mass[a] == 0.0 && bodies.inv_mass[b] == 0.0) {
                row.impulse = 0.0;
                continue;
            }
            bodies.meta[a].constrained = true;
            bodies.meta[b].constrained = true;
            if bodies.inv_mass[a] > 0.0 && bodies.inv_mass[b] > 0.0 { islands.join(a, b); }
            let mut constraint = *row;
            if a == b {
                let [first, second] = constraint.jacobian;
                constraint.jacobian = [Jacobian { linear: first.linear + second.linear, angular: first.angular + second.angular }, Jacobian::default()];
            }
            self.equations.external.push((index, Equation::new(constraint, bodies)));
        }
        let mut manifold = Manifold::default();
        for (pair_index, (pair, cache)) in contacts.current.iter_mut().enumerate() {
            let (a, b) = (&bodies.shapes[pair.0], &bodies.shapes[pair.1]);
            let (i, j) = (a.body, b.body);
            if !collide(&a.shape, &a.pose, &b.shape, &b.pose, MARGIN, &mut manifold) {
                cache.len = 0;
                continue;
            }
            if bodies.inv_mass[i] > 0.0 && bodies.inv_mass[j] > 0.0 { islands.join(i, j); }
            bodies.meta[i].contact = true;
            bodies.meta[j].contact = true;
            let (friction, elasticity) = a.material.combine(b.material);
            let normal = manifold.normal;
            let normal_acceleration = match (bodies.inv_mass[i] > 0.0, bodies.inv_mass[j] > 0.0) {
                (true, false) => -normal.dot(gravity_step),
                (false, true) => normal.dot(gravity_step),
                _ => 0.0,
            };
            let t1 = normal.any_orthonormal_vector();
            let t2 = normal.cross(t1);
            let old = *cache;
            *cache = Cache { normal, len: manifold.len as usize, ..Default::default() };
            for (point, p) in manifold.points[..cache.len].iter().enumerate() {
                let offsets = [p.pos - bodies.pos[i], p.pos - bodies.pos[j]];
                let equation = |axis, limits| Equation::new(Row::point([i, j], offsets, axis, 0.0, limits), bodies);
                let mut n = equation(normal, [0.0, f32::INFINITY]);
                let mut tangent = [equation(t1, [f32::NEG_INFINITY, f32::INFINITY]), equation(t2, [f32::NEG_INFINITY, f32::INFINITY])];
                let closing = n.speed(&bodies.velocity);
                let warm = old.impulse(p.id, normal);
                n.row.target = if p.depth >= 0.0 {
                    contact_speed(closing, normal_acceleration, elasticity, warm.normal == 0.0)
                } else { p.depth / dt };
                n.row.impulse = warm.normal;
                tangent[0].row.impulse = warm.tangent.dot(t1);
                tangent[1].row.impulse = warm.tangent.dot(t2);
                cache.points[point].feature = p.id;
                self.equations.rows.push(ContactRow { normal: n, tangent, friction, bias: (p.depth - SLOP).max(0.0) * RECOVERY / dt,
                    correction: 0.0, pair: pair_index, point });
            }
        }
        if self.parallel.solve(bodies, islands, &mut self.equations, contacts, rows) { return; }
        self.equations.solve(&mut bodies.velocity, &mut bodies.correction);
        self.equations.save(contacts, rows);
    }
}

impl Equations {
    fn save(&self, contacts: &mut Contacts, rows: &mut [Row]) {
        for (index, equation) in &self.external { rows[*index].impulse = equation.row.impulse; }
        for row in &self.rows {
            let entry = &mut contacts.current[row.pair].1.points[row.point];
            let tangent = row.tangent.iter().fold(Vec3::ZERO, |v, t| v + t.row.jacobian[1].linear * t.row.impulse);
            *entry = Impulse { feature: entry.feature, normal: row.normal.row.impulse, tangent };
        }
    }

    fn solve(&mut self, velocity: &mut Velocities, correction: &mut Velocities) {
        for (_, equation) in &self.external { equation.apply(equation.row.impulse, velocity); }
        for row in &self.rows {
            row.normal.apply(row.normal.row.impulse, velocity);
            for t in &row.tangent { t.apply(t.row.impulse, velocity); }
        }
        for _ in 0..SWEEPS {
            for (_, equation) in &mut self.external { equation.solve(velocity); }
            for row in &mut self.rows {
                row.normal.solve(velocity);
                let x = row.tangent[0].trial(velocity);
                let y = row.tangent[1].trial(velocity);
                let limit = row.friction * row.normal.row.impulse;
                let len2 = x * x + y * y;
                let scale = if len2 > limit * limit { limit / len2.sqrt() } else { 1.0 };
                row.tangent[0].set(x * scale, velocity);
                row.tangent[1].set(y * scale, velocity);
            }
        }
        // Split position impulses never contribute to published velocities or restitution.
        for _ in 0..POSITION_SWEEPS {
            for row in &mut self.rows {
                if row.bias <= 0.0 { continue; }
                let n = &row.normal;
                let next = (row.correction + (row.bias - n.speed(correction)) * n.mass).max(0.0);
                n.apply(next - row.correction, correction);
                row.correction = next;
            }
        }
    }
}

// Keep small scenes and single connected piles on the calling thread. Each large independent batch
// keeps its own dense velocities. A conveyor shared by several islands is read in each batch.
const PARALLEL_ROWS: usize = 512;
const ROWS_PER_BATCH: usize = 128;
const NO_SLOT: usize = usize::MAX;

#[derive(Default)]
struct Batch {
    equations: Equations,
    global: Vec<usize>,
    velocity: Velocities,
    correction: Velocities,
}

impl Batch {
    fn gather(&mut self, bodies: &Bodies, local: &mut [usize]) {
        self.global.clear();
        let mut resolve = |body: usize| {
            if local[body] == NO_SLOT {
                local[body] = self.global.len();
                self.global.push(body);
            }
            local[body]
        };
        for (_, equation) in &mut self.equations.external {
            equation.row.bodies = equation.row.bodies.map(&mut resolve);
        }
        for row in &mut self.equations.rows {
            let pair = row.normal.row.bodies.map(&mut resolve);
            row.normal.row.bodies = pair;
            for tangent in &mut row.tangent { tangent.row.bodies = pair; }
        }
        self.velocity.linear.clear();
        self.velocity.spin.clear();
        self.correction.linear.clear();
        self.correction.spin.clear();
        for &global in &self.global {
            self.velocity.linear.push(bodies.velocity.linear[global]);
            self.velocity.spin.push(bodies.velocity.spin[global]);
            self.correction.linear.push(bodies.correction.linear[global]);
            self.correction.spin.push(bodies.correction.spin[global]);
            local[global] = NO_SLOT;
        }
    }

    fn scatter(&self, bodies: &mut Bodies) {
        for (local, &global) in self.global.iter().enumerate() {
            if bodies.inv_mass[global] == 0.0 { continue; }
            bodies.velocity.linear[global] = self.velocity.linear[local];
            bodies.velocity.spin[global] = self.velocity.spin[local];
            bodies.correction.linear[global] = self.correction.linear[local];
            bodies.correction.spin[global] = self.correction.spin[local];
        }
    }
}

#[derive(Default)]
struct Parallel {
    sizes: Vec<usize>,
    roots: Vec<usize>,
    assigned: Vec<usize>,
    load: Vec<usize>,
    batches: Vec<Batch>,
    local: Vec<usize>,
}

impl Parallel {
    fn solve(&mut self, bodies: &mut Bodies, islands: &mut Islands, equations: &mut Equations, contacts: &mut Contacts, rows: &mut [Row]) -> bool {
        let count = equations.rows.len() + equations.external.len();
        if count < PARALLEL_ROWS { return false; }

        self.sizes.resize(bodies.pos.len(), 0);
        self.roots.clear();
        let mut root = |[a, b]: [usize; 2]| islands.root(if bodies.inv_mass[a] != 0.0 { a } else { b });
        for pair in equations.rows.iter().map(|r| r.normal.row.bodies).chain(equations.external.iter().map(|(_, e)| e.row.bodies)) {
            let id = root(pair);
            if self.sizes[id] == 0 { self.roots.push(id); }
            self.sizes[id] += 1;
        }
        let jobs = if self.roots.len() > 1 {
            self.roots.len().min(count / ROWS_PER_BATCH).min(rayon::current_num_threads())
        } else { 1 };
        if jobs < 2 {
            for &id in &self.roots { self.sizes[id] = 0; }
            return false;
        }
        self.roots.sort_unstable_by_key(|&id| (Reverse(self.sizes[id]), id));
        self.assigned.resize(bodies.pos.len(), 0);
        self.load.clear();
        self.load.resize(jobs, 0);
        for &id in &self.roots {
            let job = self.load.iter().enumerate().min_by_key(|(_, size)| **size).expect("at least two batches").0;
            self.load[job] += self.sizes[id];
            self.assigned[id] = job;
            self.sizes[id] = 0;
        }
        if self.batches.len() < jobs { self.batches.resize_with(jobs, Batch::default); }
        let batches = &mut self.batches[..jobs];
        for batch in &mut *batches {
            batch.equations.rows.clear();
            batch.equations.external.clear();
        }
        for row in equations.rows.drain(..) {
            let batch = self.assigned[root(row.normal.row.bodies)];
            batches[batch].equations.rows.push(row);
        }
        for entry in equations.external.drain(..) {
            let batch = self.assigned[root(entry.1.row.bodies)];
            batches[batch].equations.external.push(entry);
        }
        self.local.resize(bodies.pos.len(), NO_SLOT);
        for batch in &mut *batches { batch.gather(bodies, &mut self.local); }
        batches.par_iter_mut().for_each(|batch| batch.equations.solve(&mut batch.velocity, &mut batch.correction));
        for batch in batches {
            batch.scatter(bodies);
            batch.equations.save(contacts, rows);
        }
        true
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{InstanceId, world::gravity::Body};
    use glam::Mat3;

    #[test]
    fn rigid_physics_normal_response_matches_the_measured_gravity_residual() {
        let gravity_step = -196.2 / 60.0;
        let before = -32.0;
        let after = contact_speed(before + gravity_step, gravity_step, 0.5, true);
        assert!((after - (0.4985 * 32.0 - 0.00327)).abs() < 3.4e-6);
        assert!((contact_speed(-32.0, 0.0, 0.0, true) + 0.03199959).abs() < 1e-6);
        assert!(contact_speed(-0.999, 0.0, 1.0, true) < 0.0);
        assert!((contact_speed(-1.0, 0.0, 1.0, true) - 0.998).abs() < 1e-6);
        let support = 0.001 * gravity_step / 0.999;
        assert!((contact_speed(support + gravity_step, gravity_step, 1.0, false) - support).abs() < 1e-8);
    }

    #[test]
    fn rigid_physics_parallel_islands_match_a_serial_solve_with_a_shared_anchor() {
        let run = |threads| {
            let pool = rayon::ThreadPoolBuilder::new().num_threads(threads).build().unwrap();
            pool.install(|| {
                let mut bodies = Bodies::default();
                let mut rows = Vec::new();
                let world = InstanceId { index: 0, generation: 1 };
                for i in 0..=PARALLEL_ROWS {
                    let part = InstanceId { index: i as u32 + 1, generation: 1 };
                    bodies.add(world, &[part], Body { mass: 2.0, centre: Vec3::ZERO, inertia: Mat3::IDENTITY }, i == 0);
                    if i == 0 { continue; }
                    bodies.meta[i].prepared = true;
                    let a = if i % 2 == 0 { i - 1 } else { 0 };
                    let mut row = Row::point([a, i], [Vec3::Y, Vec3::Z], Vec3::X, 2.0, [-100.0, 100.0]);
                    row.impulse = i as f32 * 0.001;
                    rows.push(row);
                }
                bodies.velocity.linear[0] = Vec3::X * 7.0;
                let mut islands = Islands::default();
                islands.begin(bodies.pos.len(), &bodies.awake);
                let mut solver = Solver::default();
                solver.step(&mut bodies, &mut Contacts::default(), &mut islands, &mut rows, 1.0 / 240.0, Vec3::ZERO);
                assert_eq!(bodies.velocity.linear[0], Vec3::X * 7.0);
                assert_eq!(solver.parallel.batches.len(), if threads == 1 { 0 } else { 2 });
                (bodies.velocity.linear, bodies.velocity.spin, rows.iter().map(|r| r.impulse).collect::<Vec<_>>())
            })
        };
        assert_eq!(run(1), run(2));
    }
}
