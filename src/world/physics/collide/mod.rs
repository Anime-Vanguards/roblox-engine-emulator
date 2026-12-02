use std::sync::Arc;
use glam::{Mat3, Vec3};

mod sphere;

/// A convex piece in its original mesh coordinates. Each collider supplies its own scale.
#[derive(Clone, Debug)]
pub struct Hull {
    pub vertices: Vec<Vec3>,
    pub faces: Vec<Vec<u32>>,
}

#[derive(Clone, Debug)]
pub enum Shape {
    Ball { r: f32 },
    Box { half: Vec3 },
    Cylinder { r: f32, half_len: f32 },
    Wedge { half: Vec3 },
    CornerWedge { half: Vec3 },
    Hull { hull: Arc<Hull>, scale: Vec3 },
}

#[derive(Clone, Copy, Debug)]
pub struct Pose {
    pub pos: Vec3,
    pub rot: Mat3,
}

impl Pose {
    pub const IDENTITY: Self = Self { pos: Vec3::ZERO, rot: Mat3::IDENTITY };

    pub fn compose(self, local: Self) -> Self {
        Self { pos: self.pos + self.rot * local.pos, rot: self.rot * local.rot }
    }
}

#[derive(Clone, Copy, Default, Debug)]
pub struct ContactPoint {
    pub pos: Vec3,
    pub depth: f32,
    pub id: u32,
}

#[derive(Clone, Copy, Default, Debug)]
pub struct Manifold {
    pub normal: Vec3,
    pub points: [ContactPoint; 4],
    pub len: u8,
}

/// Surface midpoints with positive depth for overlap. The normal points from A towards B.
pub fn collide(a: &Shape, pa: &Pose, b: &Shape, pb: &Pose, margin: f32, out: &mut Manifold) -> bool {
    out.len = 0;
    match (a, b) {
        (Shape::Ball { r: ra }, Shape::Ball { r: rb }) => sphere::balls(pa.pos, *ra, pb.pos, *rb, margin, out),
        (Shape::Ball { r }, Shape::Box { half }) => sphere::ball_box(pa.pos, *r, pb, *half, margin, out),
        (Shape::Box { half }, Shape::Ball { r }) => {
            let hit = sphere::ball_box(pb.pos, *r, pa, *half, margin, out);
            if hit { out.normal = -out.normal; }
            hit
        }
        _ => false,
    }
}
