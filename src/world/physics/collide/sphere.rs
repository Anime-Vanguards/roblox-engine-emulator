use glam::Vec3;
use super::{ContactPoint, Manifold, Pose};

fn point(out: &mut Manifold, normal: Vec3, pos: Vec3, depth: f32, id: u32) -> bool {
    out.normal = normal;
    out.points[0] = ContactPoint { pos, depth, id };
    out.len = 1;
    true
}

pub(super) fn balls(a: Vec3, ra: f32, b: Vec3, rb: f32, margin: f32, out: &mut Manifold) -> bool {
    let delta = b - a;
    let distance = delta.length();
    let depth = ra + rb - distance;
    if depth < -margin { return false; }
    let normal = if distance > 0.0 { delta / distance } else { Vec3::X };
    point(out, normal, a + normal * (ra - depth * 0.5), depth, 0)
}

pub(super) fn ball_box(centre: Vec3, r: f32, box_pose: &Pose, half: Vec3, margin: f32, out: &mut Manifold) -> bool {
    let local = box_pose.rot.transpose() * (centre - box_pose.pos);
    let delta = local.clamp(-half, half) - local;
    let distance = delta.length();
    let (direction, depth, id) = if distance > 0.0 {
        let depth = r - distance;
        if depth < -margin { return false; }
        let feature = |axis: usize| if local[axis] < -half[axis] { 1 } else if local[axis] > half[axis] { 2 } else { 0 };
        (delta / distance, depth, feature(0) + 3 * feature(1) + 9 * feature(2))
    } else {
        let gaps = half - local.abs();
        let axis = if gaps.x <= gaps.y && gaps.x <= gaps.z { 0 } else if gaps.y <= gaps.z { 1 } else { 2 };
        let mut inward = Vec3::ZERO;
        inward[axis] = if local[axis] >= 0.0 { -1.0 } else { 1.0 };
        (inward, r + gaps[axis], [1, 3, 9][axis] * if inward[axis] < 0.0 { 2 } else { 1 })
    };
    let normal = box_pose.rot * direction;
    point(out, normal, centre + normal * (r - depth * 0.5), depth, id)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::world::physics::collide::{Shape, collide};
    use glam::Mat3;

    #[test]
    fn reversed_sphere_box_preserves_witnesses_and_features() {
        let shape = Shape::Box { half: Vec3::ONE };
        let ball = Shape::Ball { r: 0.5 };
        let b = Pose { pos: Vec3::ZERO, rot: Mat3::from_rotation_z(0.7) };
        let mut m = Manifold::default();
        for (x, expected) in [(0.8, 0.7), (1.3, 0.2), (1.55, -0.05)] {
            let a = Pose { pos: b.rot * (Vec3::X * x), rot: Mat3::IDENTITY };
            assert!(collide(&ball, &a, &shape, &b, 0.06, &mut m));
            let (n, p) = (m.normal, m.points[0]);
            assert!((p.depth - expected).abs() < 1e-6);
            assert!((p.pos - n * p.depth * 0.5).distance(b.rot.x_axis) < 1e-6);
            assert!(collide(&shape, &b, &ball, &a, 0.06, &mut m));
            assert_eq!(m.normal, -n);
            assert_eq!((m.points[0].pos, m.points[0].id), (p.pos, p.id));
        }
        let away = Pose { pos: Vec3::splat(8.0), rot: Mat3::IDENTITY };
        assert!(!collide(&ball, &away, &shape, &b, 0.06, &mut m));
        assert_eq!(m.len, 0);
    }
}
