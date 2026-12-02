use std::ops::Range;
use glam::{Mat3, Quat, Vec3};
use crate::InstanceId;
use super::{collide::{Pose, Shape}, contact::Material};
use crate::world::gravity::{Body, Motion};

pub type BodyId = usize;

pub(super) struct Assembly {
    pub parts: Range<usize>,
    pub shapes: Range<usize>,
    pub world: InstanceId,
    pub root: InstanceId,
    pub radius: f32,
    pub refresh: bool,
    pub first: bool,
    pub prepared: bool,
    pub near: bool,
    pub contact: bool,
    pub constrained: bool,
    pub held: bool,
    pub reframe: bool,
    pub changed: bool,
    pub quiet: f32,
    pub recheck: bool,
    pub predicted: Motion,
    pub start: Vec3,
    pub start_rot: Quat,
    pub last_linear: Vec3,
    pub last_spin: Vec3,
}

pub(super) struct Collider {
    pub body: BodyId,
    pub part: InstanceId,
    pub shape: Shape,
    /// Origin and axes in the part's local frame. Convex pieces of a part have separate poses.
    pub local: Pose,
    pub from_body: Pose,
    pub pose: Pose,
    /// Index in the assembly's flat parts array, also addressing part_pose and part_shapes.
    pub part_index: usize,
    pub centre: Vec3,
    pub half: Vec3,
    pub group: u32,
    pub mask: u32,
    pub material: Material,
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

impl Velocities {
    fn push(&mut self) {
        self.linear.push(Vec3::ZERO);
        self.spin.push(Vec3::ZERO);
    }
}

#[derive(Default)]
pub(super) struct Bodies {
    pub meta: Vec<Assembly>,
    pub parts: Vec<InstanceId>,
    pub part_pose: Vec<Pose>,
    pub part_shapes: Vec<Range<usize>>,
    pub shapes: Vec<Collider>,
    pub pos: Vec<Vec3>,
    pub rot: Vec<Quat>,
    pub rot_mat: Vec<Mat3>,
    pub velocity: Velocities,
    pub correction: Velocities,
    pub inv_mass: Vec<f32>,
    pub inv_inertia: Vec<Mat3>,
    local_inverse: Vec<Mat3>,
    local_inertia: Vec<Mat3>,
    pub awake: Vec<BodyId>,
    pub by_part: Vec<Option<(InstanceId, BodyId, usize)>>,
}

impl Bodies {
    pub fn add(&mut self, world: InstanceId, parts: &[InstanceId], body: Body, anchored: bool) -> BodyId {
        let id = self.pos.len();
        let start = self.parts.len();
        self.parts.extend_from_slice(parts);
        self.meta.push(Assembly {
            root: parts[0], world, parts: start..self.parts.len(), shapes: self.shapes.len()..self.shapes.len(),
            first: true, refresh: true, prepared: false, near: false, contact: false, constrained: false, held: false, reframe: false, changed: false, quiet: 0.0, recheck: false, radius: 0.0,
            start: body.centre, start_rot: Quat::IDENTITY, last_linear: Vec3::ZERO, last_spin: Vec3::ZERO,
            predicted: Motion { linear: Vec3::ZERO, omega: Vec3::ZERO, moved: Vec3::ZERO, turn: Quat::IDENTITY, centre: None },
        });
        self.pos.push(body.centre);
        self.rot.push(Quat::IDENTITY);
        self.rot_mat.push(Mat3::IDENTITY);
        self.velocity.push();
        self.correction.push();
        self.inv_mass.push(if anchored || body.mass <= 0.0 { 0.0 } else { body.mass.recip() });
        let inverse = if anchored || body.inertia.determinant().abs() <= 1e-12 { Mat3::ZERO } else { body.inertia.inverse() };
        self.local_inverse.push(inverse);
        self.local_inertia.push(body.inertia);
        self.inv_inertia.push(inverse);
        for (offset, &part) in parts.iter().enumerate() {
            let slot = part.index as usize;
            if self.by_part.len() <= slot { self.by_part.resize(slot + 1, None); }
            self.by_part[slot] = Some((part, id, start + offset));
        }
        if !anchored { self.awake.push(id); }
        id
    }

    pub fn find(&self, part: InstanceId) -> Option<BodyId> {
        self.slot(part).map(|(_, id, _)| id)
    }

    pub fn same_assembly(&self, id: BodyId, new: &Bodies) -> bool {
        let m = &self.meta[id];
        if m.changed || m.reframe { return false; }
        let Some(next) = new.find(m.root) else { return false };
        let n = &new.meta[next];
        n.root == m.root && n.world == m.world && new.inv_mass[next] == self.inv_mass[id]
            && self.parts[m.parts.clone()] == new.parts[n.parts.clone()]
    }

    pub fn slot(&self, part: InstanceId) -> Option<(InstanceId, BodyId, usize)> {
        self.by_part.get(part.index as usize).copied().flatten().filter(|(p, _, _)| *p == part)
    }

    #[inline]
    pub fn place_shapes(&mut self, id: BodyId) {
        let pos = self.pos[id];
        if self.rot[id] == Quat::IDENTITY {
            for shape in &mut self.shapes[self.meta[id].shapes.clone()] {
                shape.pose = Pose { pos: pos + shape.from_body.pos, rot: shape.from_body.rot };
            }
        } else {
            let rot = self.rot_mat[id];
            for shape in &mut self.shapes[self.meta[id].shapes.clone()] {
                shape.pose = if shape.from_body.pos == Vec3::ZERO && shape.from_body.rot == Mat3::IDENTITY {
                    Pose { pos, rot }
                } else {
                    Pose { pos: pos + rot * shape.from_body.pos, rot: rot * shape.from_body.rot }
                };
            }
        }
    }

    #[inline]
    pub fn momentum(&self, id: BodyId) -> Vec3 {
        let r = self.rot_mat[id];
        r * (self.local_inertia[id] * (r.transpose() * self.velocity.spin[id]))
    }

    pub fn set_frame(&mut self, id: BodyId, body: Body) {
        self.pos[id] = body.centre;
        self.rot[id] = Quat::IDENTITY;
        self.rot_mat[id] = Mat3::IDENTITY;
        self.local_inertia[id] = body.inertia;
        let inverse = if self.inv_mass[id] == 0.0 || body.inertia.determinant().abs() <= 1e-12 { Mat3::ZERO } else { body.inertia.inverse() };
        self.local_inverse[id] = inverse;
        self.inv_inertia[id] = inverse;
        self.meta[id].refresh = true;
        self.meta[id].quiet = 0.0;
    }

    pub fn rotate(&mut self, id: BodyId, turn: Quat) {
        if turn == Quat::IDENTITY { return; }
        self.orientation(id, (turn * self.rot[id]).normalize());
    }

    pub fn orientation(&mut self, id: BodyId, rotation: Quat) {
        self.rot[id] = rotation;
        let r = Mat3::from_quat(rotation);
        self.rot_mat[id] = r;
        self.inv_inertia[id] = r * self.local_inverse[id] * r.transpose();
    }
}
