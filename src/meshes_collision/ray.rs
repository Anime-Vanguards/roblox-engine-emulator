//! Sharp surfaces used by spatial queries. Collision cooking shrinks the physical core only.
use glam::{DVec3, Vec3};

use super::Hull;
use crate::State;
use crate::world::query::{self, Shape, Solid};

/// A ray crosses an explicit sheet from either side. Its two faces bound one polygon in a plane.
fn sheet_ray(hull: &Hull, o: DVec3, d: DVec3) -> Option<(f64, DVec3)> {
    let face = &hull.faces()[0];
    let vertex = |i: u32| hull.vertices()[i as usize].as_dvec3();
    let n = hull.normals()[0];
    let speed = d.dot(n);
    if speed == 0.0 { return None; }
    let time = (vertex(face[0]) - o).dot(n) / speed;
    if !(time > 0.0 && time < 1.0) { return None; }
    let point = o + d * time;
    let mut previous = vertex(*face.last()?);
    for &i in face {
        let next = vertex(i);
        if (next - previous).cross(point - previous).dot(n) < 0.0 { return None; }
        previous = next;
    }
    Some((time, if speed < 0.0 { n } else { -n }))
}

/// Intersect the ray with the original face planes. Keeping the per-part scale on the ray
/// preserves the shared vertices, polygon order and sharp boundary of every piece.
fn hull_ray(hull: &Hull, o: DVec3, d: DVec3) -> Option<(f64, DVec3)> {
    if hull.faces().len() == 2 { return sheet_ray(hull, o, d); }
    let (mut enter, mut exit) = (f64::NEG_INFINITY, f64::INFINITY);
    let mut normal = DVec3::ZERO;
    for (face, &n) in hull.faces().iter().zip(hull.normals()) {
        let distance = (o - hull.vertices()[face[0] as usize].as_dvec3()).dot(n);
        let speed = d.dot(n);
        if speed == 0.0 {
            if distance > 0.0 { return None; }
        } else {
            let time = -distance / speed;
            if speed < 0.0 && time > enter {
                enter = time;
                normal = n;
            } else if speed > 0.0 {
                exit = exit.min(time);
            }
            if enter > exit { return None; }
        }
    }
    (enter > 0.0 && enter < 1.0).then_some((enter, normal))
}

/// Fraction along the world ray and the part-local normal. In two 0.747 landing-scale takes,
/// the five-stud Hull sheet was hit at local Y 750; its physical core reaches Y 735.
pub(crate) fn intersect(state: &State, solid: &Solid, origin: Vec3, direction: Vec3) -> Option<(f32, Vec3)> {
    if let Shape::Box(half) = solid.shape {
        if let Some((geometry, scale)) = super::geometry(state, solid.part, half * 2.0) {
            let inverse = solid.frame.inverse();
            let scale = scale.as_dvec3();
            let o = inverse.transform_point3(origin).as_dvec3() / scale;
            let d = inverse.transform_vector3(direction).as_dvec3() / scale;
            let (time, normal) = geometry.iter().filter_map(|piece| hull_ray(&piece.hull, o, d))
                .min_by(|a, b| a.0.total_cmp(&b.0))?;
            return Some((time as f32, (normal / scale).try_normalize()?.as_vec3()));
        }
        let physical = super::box_half(state, solid.part, half);
        if physical != half {
            let inverse = solid.frame.inverse();
            return query::ray_box(inverse.transform_point3(origin), inverse.transform_vector3(direction), physical);
        }
    }
    query::ray_solid(solid, origin, direction, 0.0)
}
