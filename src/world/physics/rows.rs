//! One scalar velocity constraint. Body indices address the current assembly layout.
//! The projected impulse is in mass * studs/s for a point row and torque * seconds for an angular row.
use glam::Vec3;
use crate::{Engine, InstanceId, State};
use super::{body::Bodies, collide::Pose};
pub use super::body::BodyId;

#[derive(Clone, Copy, Default)]
pub struct Jacobian {
    pub linear: Vec3,
    pub angular: Vec3,
}

#[derive(Clone, Copy)]
pub struct Row {
    pub bodies: [BodyId; 2],
    pub jacobian: [Jacobian; 2],
    pub target: f32,
    pub min_impulse: f32,
    pub max_impulse: f32,
    pub impulse: f32,
}

impl Row {
    /// Constrain one body against the inertial world, including a pure torque row.
    pub fn single(body: BodyId, jacobian: Jacobian, target: f32, limits: [f32; 2]) -> Self {
        Self { bodies: [body, body], jacobian: [jacobian, Jacobian::default()], target, min_impulse: limits[0], max_impulse: limits[1], impulse: 0.0 }
    }

    /// Constrain B's point velocity minus A's along a unit world axis. Offsets are measured from each centre of mass.
    pub fn point(bodies: [BodyId; 2], offsets: [Vec3; 2], axis: Vec3, target: f32, limits: [f32; 2]) -> Self {
        Self { bodies, jacobian: [Jacobian { linear: -axis, angular: offsets[0].cross(-axis) },
            Jacobian { linear: axis, angular: offsets[1].cross(axis) }], target, min_impulse: limits[0], max_impulse: limits[1], impulse: 0.0 }
    }
}

/// Read-only state for a solver substep. Keep InstanceIds across frames and resolve them here.
pub struct Step<'a> {
    pub state: &'a State,
    pub dt: f32,
    bodies: &'a Bodies,
}

impl Step<'_> {
    pub fn body(&self, part: InstanceId) -> Option<BodyId> { self.bodies.find(part) }
    pub fn centre(&self, id: BodyId) -> Vec3 { self.bodies.pos[id] }
    pub fn velocities(&self, id: BodyId) -> (Vec3, Vec3) { (self.bodies.velocity.linear[id], self.bodies.velocity.spin[id]) }

    /// True for a body participating in this step. An anchored endpoint can still have conveyor velocity.
    pub fn awake(&self, id: BodyId) -> bool { self.bodies.meta[id].prepared && !self.bodies.meta[id].held }

    pub fn part_pose(&self, part: InstanceId) -> Option<Pose> {
        let (_, id, index) = self.bodies.slot(part)?;
        Some(Pose { pos: self.bodies.pos[id], rot: glam::Mat3::from_quat(self.bodies.rot[id]) }.compose(self.bodies.part_pose[index]))
    }
}

pub trait Source {
    /// An installed package can skip the substeps when it has no active constraints.
    fn active(&self) -> bool { true }
    fn emit(&mut self, step: &Step<'_>, rows: &mut Vec<Row>);
    /// Solved impulses in emission order, for warm starting and force readings.
    fn solved(&mut self, _rows: &[Row]) {}
}

pub fn register(engine: &Engine, source: impl Source + 'static) {
    if let Some(scene) = &mut engine.state.borrow_mut().physics { scene.sources.list.push(Box::new(source)); }
}

/// Wake a mechanism after a limit, control input or applied force changes.
pub fn wake(state: &mut State, part: InstanceId) {
    if let Some(scene) = &mut state.physics && let Some(id) = scene.bodies.find(part) {
        scene.sleep_changed |= scene.sleep.wake(&mut scene.bodies, id);
    }
}

#[derive(Default)]
pub(super) struct Sources {
    list: Vec<Box<dyn Source>>,
    ends: Vec<usize>,
    pub rows: Vec<Row>,
}

impl Sources {
    pub fn active(&self) -> bool { self.list.iter().any(|source| source.active()) }

    pub fn emit(&mut self, state: &State, bodies: &Bodies, dt: f32) {
        self.rows.clear();
        self.ends.clear();
        let step = Step { state, bodies, dt };
        for source in &mut self.list {
            if source.active() { source.emit(&step, &mut self.rows); }
            self.ends.push(self.rows.len());
        }
    }

    pub fn solved(&mut self) {
        let mut start = 0;
        for (source, &end) in self.list.iter_mut().zip(&self.ends) {
            source.solved(&self.rows[start..end]);
            start = end;
        }
    }
}
