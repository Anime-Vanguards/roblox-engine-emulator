//! Sharp surfaces used by spatial queries. Collision cooking shrinks the physical core only.
use glam::{DVec3, Vec3};

use super::{Hull, Piece};
use crate::State;
use crate::world::query::{self, RaySurface, Shape, Solid};
use crate::world::physics::collide::{self, Pose, Shape as ColliderShape};

/// A ray crosses an explicit sheet from either side. Its two faces bound one polygon in a plane.
fn sheet_ray(hull: &Hull, o: DVec3, d: DVec3) -> Option<(f64, DVec3)> {
    let face = &hull.faces()[0];
    let vertex = |i: u32| hull.vertices()[i as usize].as_dvec3();
    let n = hull.normals()[0];
    let speed = d.dot(n);
    if speed == 0.0 {
        if (o - vertex(face[0])).dot(n) != 0.0 { return None; }
        // Both 0.747 flat-bounds takes entered a sheet along its own plane at the perimeter.
        let (mut enter, mut exit) = (f64::NEG_INFINITY, f64::INFINITY);
        let mut normal = DVec3::ZERO;
        let mut previous = vertex(*face.last()?);
        for &i in face {
            let next = vertex(i);
            let edge = (next - previous).cross(n);
            let distance = (o - previous).dot(edge);
            let rate = d.dot(edge);
            if rate < 0.0 {
                let t = -distance / rate;
                if t > enter { enter = t; normal = edge; }
            } else if rate > 0.0 {
                exit = exit.min(-distance / rate);
            } else if distance > 0.0 { return None; }
            if enter > exit { return None; }
            previous = next;
        }
        return (enter > 0.0 && enter < 1.0).then_some((enter, normal));
    }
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
pub(crate) fn intersect(state: &State, solid: &Solid, origin: Vec3, direction: Vec3) -> Option<RaySurface> {
    if let Shape::Box(half) = solid.shape {
        if let Some((geometry, scale)) = super::geometry(state, solid.part, half * 2.0) {
            let inverse = solid.frame.inverse();
            let scale = scale.as_dvec3();
            let o = inverse.transform_point3(origin).as_dvec3() / scale;
            let d = inverse.transform_vector3(direction).as_dvec3() / scale;
            let start = o * scale;
            let path = d * scale;
            if let Some(hit) = super::query::parallel_sheet_cast(&geometry, scale.as_vec3(), start, path) {
                let (time, normal, position) = hit?;
                return Some(RaySurface { time: time as f32, local_normal: normal.as_vec3(),
                    position: Some(solid.frame.transform_point3(position.as_vec3())) });
            }
            let (time, normal, position) = pieces_ray(&geometry, scale, (o, d), (start, path), true)?;
            return Some(RaySurface { time: time as f32, local_normal: normal.as_vec3(),
                position: Some(solid.frame.transform_point3(position.as_vec3())) });
        }
        let physical = super::box_half(state, solid.part, half);
        if physical != half {
            let inverse = solid.frame.inverse();
            return query::ray_box(inverse.transform_point3(origin), inverse.transform_vector3(direction), physical).map(RaySurface::from);
        }
    }
    query::ray_solid(solid, origin, direction, 0.0).map(RaySurface::from)
}

/// The pieces' nearest hit on a ray: `start` + `path` in the part's scaled space, `o` + `d` the same ray in the pieces'
/// own coordinates (the fraction along it, the part-local normal and the point); none on a start inside or on one of
/// several pieces. With `cull` the pieces the ray cannot reach are left out ([`reach`]): the same answer, without each
/// piece's distance and cast for a ray that passes far from it (tests: a compound's every piece against its culled
/// ones).
pub(super) fn pieces_ray(geometry: &[Piece], scale: DVec3, (o, d): (DVec3, DVec3), (start, path): (DVec3, DVec3), cull: bool) -> Option<(f64, DVec3, DVec3)> {
    let point = ColliderShape::Ball { r: 0.0 };
    let surface = |piece: &Piece| ColliderShape::Hull { hull: piece.hull.clone(), scale: scale.as_vec3() };
    // Both native query-boundaries takes suppressed the entire union on a start
    // inside, on, or 0.0001 studs outside the first piece.
    if geometry.len() > 1 && geometry.iter().any(|piece| {
        piece.hull.faces().len() > 2
            && (!cull || {
                let (low, high) = reach(piece, scale, start, path);
                start.cmpge(low).all() && start.cmple(high).all()
            })
            && collide::proximity(&point, &Pose::IDENTITY, start, &surface(piece), &Pose::IDENTITY)
                .is_some_and(|p| p.distance <= 0.0 || p.distance * p.distance <= f64::from(f32::EPSILON))
    }) { return None; }
    geometry.iter().filter(|piece| !cull || {
        let (low, high) = reach(piece, scale, start, path);
        meets(low, high, start, path)
    }).filter_map(|piece| {
        let shape = surface(piece);
        if let Some(hit) = collide::point_cast(&shape, &Pose::IDENTITY, start, path) { return Some(hit); }
        // A finite crossing of the face planes also covers a grazing edge when the
        // support simplex stops at a repeated vertex before proving separation.
        let (t, n) = hull_ray(&piece.hull, o, d)?;
        let retreat = (t * 0.5).min(1e-5 / path.length());
        let before = start + path * (t - retreat);
        let normal = collide::proximity(&point, &Pose::IDENTITY, before, &shape, &Pose::IDENTITY)
            .filter(|near| near.distance > 0.0).map_or_else(|| (n / scale).normalize(), |near| near.normal);
        Some((t, normal, start + path * t))
    }).min_by(|a,b| a.2.distance_squared(start).total_cmp(&b.2.distance_squared(start)))
}

/// A piece's box in the part's scaled space, widened so that a start outside it is farther from the piece than the
/// start's inside test reaches (sqrt(f32::EPSILON), 0.000345 studs) and a ray that misses it is one no cast of the piece
/// hits: its hits lie on the piece, the f32 support cast's within that same tolerance and its rounding at the ray's
/// distances, which 0.01 studs and 1e-5 of the largest coordinate cover with room (a hundred-odd ulps). The pieces are
/// the plain hulls at the part's scale, as [`pieces_ray`] makes them: a cooked piece's box would be scaled by its core
/// fraction, widened by the contact rim and moved by its pose.
fn reach(piece: &Piece, scale: DVec3, start: DVec3, path: DVec3) -> (DVec3, DVec3) {
    let a = (piece.centre - piece.half).as_dvec3() * scale;
    let b = (piece.centre + piece.half).as_dvec3() * scale;
    let (low, high) = (a.min(b), a.max(b));
    let largest = start.abs().max((start + path).abs()).max(low.abs()).max(high.abs()).max_element();
    let margin = DVec3::splat(0.01 + 1e-5 * largest);
    (low - margin, high + margin)
}

/// Whether the segment `start` + `path` · [0, 1] meets the box `low`..`high` (a slab test; a ray of NaNs meets it).
fn meets(low: DVec3, high: DVec3, start: DVec3, path: DVec3) -> bool {
    let (mut enter, mut exit) = (0.0_f64, 1.0_f64);
    for axis in 0..3 {
        let (from, along) = (start[axis], path[axis]);
        if along == 0.0 {
            if from < low[axis] || from > high[axis] {
                return false;
            }
            continue;
        }
        let (near, far) = ((low[axis] - from) / along, (high[axis] - from) / along);
        let (near, far) = if near <= far { (near, far) } else { (far, near) };
        enter = enter.max(near);
        exit = exit.min(far);
        if enter > exit {
            return false;
        }
    }
    true
}
