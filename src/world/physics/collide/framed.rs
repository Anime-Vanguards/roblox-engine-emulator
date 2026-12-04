//! The Next Generation solver's touch test for a face of a flat-faced solid (FRICTION-O, Studio 0.749).
use super::poly::{Frame, Placed};
use super::{Manifold, Pose, Shape};

/// A face counts as the contact's face when its normal is this close to the contact normal.
const ALIGNED: f64 = 1.0 - 1e-6;

/// Clears the overlaps that a float32 coordinate in a face's own frame cannot hold. Studio measures a point against a
/// face in the frame of the face's body, in float32. A point lying on a face sits at that face's local offset `h` along
/// its normal, so an overlap of less than half a float32 step below `h` rounds away and the pair waits for its contact:
/// - `shapes/{wedge,block,truss,cornerwedge,cylinder}-on-wedge`, `*-on-cornerwedge`: the anchored support is turned by
///   `CFrame.Angles(math.rad(180), 0, 0)`, and float32 sin(pi) = -8.74e-8 tilts its top face. The resting body's
///   bottom corners at z = ±1 lie ±8.74e-8 into it. At its offset of 3 studs that is under half a step (1.19e-7), and
///   Studio's body falls 0.00342 untilted on frame 1, on all four residues, like a body set exactly on a face.
///   Measured in f64, the deeper corners overlapped at once and tilted the body 9.9e-4 about x.
/// - friction/ramp-threshold-*: boxes 2.4e-7 to 9.5e-7 into their ramps, whole float32 steps, make their contact at once.
///
/// CONTACT-O's framed ball-box test is the same rule for a ball centre (measure-contact/contact-gap), so ball contacts
/// are left to it. The depths that stay are still measured in the world. Which body's frame Studio uses when both
/// bodies show a face is not measured. A point stays only when every such face keeps it, which fits the cases above.
pub fn round_to_faces(a: &Shape, pa: &Pose, b: &Shape, pb: &Pose, out: &mut Manifold) {
    if matches!(a, Shape::Ball { .. }) || matches!(b, Shape::Ball { .. }) { return; }
    let n = out.normal.as_dvec3();
    let mut offsets = [None; 2];
    for (offset, (shape, pose, outward)) in offsets.iter_mut().zip([(a, pa, n), (b, pb, -n)]) {
        if !matches!(shape, Shape::Box { .. } | Shape::Wedge { .. } | Shape::CornerWedge { .. } | Shape::Hull { .. }) {
            continue;
        }
        let frame = Frame::new(shape, pose);
        let placed = Placed::new(shape, &frame, pose, pose.pos);
        let face = placed.best_face(outward);
        let normal = placed.normal(face);
        if normal.dot(outward) < ALIGNED { continue; }
        let h = placed.indices(face).iter().map(|&i| placed.vertex(i).dot(normal)).fold(f64::NEG_INFINITY, f64::max);
        *offset = Some(h as f32);
    }
    for p in &mut out.points[..usize::from(out.len)] {
        if p.depth > 0.0 && offsets.iter().flatten().any(|&h| h - p.depth == h) {
            p.depth = 0.0;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::collide;
    use super::*;
    use glam::{Mat3, Vec3};

    fn deepest(m: &Manifold) -> f32 {
        m.points[..usize::from(m.len)].iter().map(|p| p.depth).fold(f32::NEG_INFINITY, f32::max)
    }

    #[test]
    fn nextgen_overlap_under_half_a_float_step_of_a_turned_face_rounds_away() {
        // shapes/*-on-wedge frame 1: the support is turned by CFrame.Angles(math.rad(180), 0, 0) in float32.
        let support = Shape::Wedge { half: Vec3::splat(3.0) };
        let support_pose = Pose { pos: Vec3::new(-14.0, 0.0, 0.0), rot: Mat3::from_rotation_x(std::f32::consts::PI) };
        assert!(support_pose.rot.y_axis.z.abs() > 8e-8, "float32 sin(pi) tilts the face");
        let rest_pose = Pose { pos: Vec3::new(-14.0, 4.0, 0.0), rot: Mat3::IDENTITY };
        for rest in [Shape::Wedge { half: Vec3::ONE }, Shape::Box { half: Vec3::ONE }, Shape::CornerWedge { half: Vec3::ONE }] {
            for flip in [false, true] {
                let mut m = Manifold::default();
                let (a, pa, b, pb) = if flip { (&rest, &rest_pose, &support, &support_pose) } else { (&support, &support_pose, &rest, &rest_pose) };
                assert!(collide(a, pa, b, pb, 0.01, &mut m), "{rest:?}");
                assert!(deepest(&m) > 0.0 && deepest(&m) < 1.2e-7, "{rest:?} flip {flip}: world overlap {}", deepest(&m));
                round_to_faces(a, pa, b, pb, &mut m);
                assert!(deepest(&m) <= 0.0, "{rest:?} flip {flip}");
            }
        }
    }

    #[test]
    fn nextgen_overlap_a_float_coordinate_holds_stays() {
        // A whole float32 step below a face's offset is an overlap: 1 - 1.19e-7 is a float32 value at an offset of 1 stud.
        let cube = Shape::Box { half: Vec3::ONE };
        let below = Pose { pos: Vec3::new(4.0, 0.0, -2.0), rot: Mat3::IDENTITY };
        let above = Pose { pos: Vec3::new(4.0, 2.0 - f32::EPSILON, -2.0), rot: Mat3::IDENTITY };
        let mut m = Manifold::default();
        assert!(collide(&cube, &below, &cube, &above, 0.01, &mut m));
        let before = deepest(&m);
        assert!(before > 0.0);
        round_to_faces(&cube, &below, &cube, &above, &mut m);
        assert_eq!(deepest(&m), before);
        // 2.4e-7 deep at a 3-stud offset is a whole float step (± the tilt's 8.74e-8): it stays too.
        let wedge = Shape::Wedge { half: Vec3::splat(3.0) };
        let floor = Pose { pos: Vec3::ZERO, rot: Mat3::from_rotation_x(std::f32::consts::PI) };
        let sunk = Pose { pos: Vec3::new(0.0, 4.0 - 2.0 * f32::EPSILON, 0.0), rot: Mat3::IDENTITY };
        assert!(collide(&wedge, &floor, &cube, &sunk, 0.01, &mut m));
        assert!(deepest(&m) > 1.0e-7);
        round_to_faces(&wedge, &floor, &cube, &sunk, &mut m);
        assert!(deepest(&m) > 1.0e-7);
    }
}
