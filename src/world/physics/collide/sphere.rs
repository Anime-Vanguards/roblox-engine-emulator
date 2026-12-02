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
    let gaps = local.abs() - half;
    if gaps.cmpgt(Vec3::ZERO).bitmask().count_ones() <= 1 {
        let axis = if gaps.x >= gaps.y && gaps.x >= gaps.z { 0 } else if gaps.y >= gaps.z { 1 } else { 2 };
        let positive = local[axis] >= 0.0;
        let outward = box_pose.rot.col(axis) * if positive { 1.0 } else { -1.0 };
        // Measuring from the world face preserves the sphere's low bits on a thick slab.
        // Studio 0.747 overlap keeps them while correcting a 0.25-stud initial penetration.
        let plane = box_pose.pos + outward * half[axis];
        let depth = r - (centre - plane).dot(outward);
        if depth < -margin { return false; }
        let feature = [1, 3, 9][axis] * if positive { 2 } else { 1 };
        return point(out, -outward, centre - outward * (r - depth * 0.5), depth, feature);
    }
    let delta = local.clamp(-half, half) - local;
    let distance = delta.length();
    let depth = r - distance;
    if depth < -margin { return false; }
    let normal = box_pose.rot * (delta / distance);
    let feature = |axis: usize| if local[axis] < -half[axis] { 1 } else if local[axis] > half[axis] { 2 } else { 0 };
    point(out, normal, centre + normal * (r - depth * 0.5), depth, feature(0) + 3 * feature(1) + 9 * feature(2))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::world::physics::collide::{Shape, collide};
    use glam::Mat3;

    #[test]
    fn rigid_physics_sphere_measures_depth_from_the_near_face_of_a_thick_slab() {
        let slab = Pose { pos: Vec3::new(0.0, -24.0, 0.0), rot: Mat3::IDENTITY };
        let centre = Vec3::new(0.0, 1.947481, 0.0);
        let mut m = Manifold::default();
        assert!(ball_box(centre, 2.0, &slab, Vec3::new(8.0, 24.0, 8.0), 0.0, &mut m));
        assert_eq!(m.normal, Vec3::NEG_Y);
        assert_eq!(m.points[0].depth.to_bits(), (2.0 - centre.y).to_bits());
    }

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
