//! Face queries for trusses and separated rungs. Studio 0.747 measure-humanoid/climbing
//! rejected both the smooth wall and a three-stud gap on the two-stud-tall root.
use glam::Vec3;
use super::{floor::{self, Footprint, Sensor}, super::{collide::Shape, rows::{BodyId, Step}}};

#[derive(Clone, Copy)]
pub(super) struct Ladder {
    pub body: BodyId,
    pub toward: Vec3,
}

// climbing-slit-sweep held R6s facing a vertical wall at 0.55 stud. In each
// of two 6,416-layout sweeps, openings crossed a sample at floor + b + k*T/21.
// The 0.01-stud cases bound b to [0.298573, 0.300001]. Stations 5 through 19
// were resolved. An unbroken face, an overlap or a single exposed lip did not work.
struct WallSamples {
    origin: f32,
    spacing: f32,
    occupied: u32,
    face: Option<(f32, Ladder)>,
    mixed_faces: bool,
}

impl WallSamples {
    fn new(floor: f32, spacing: f32) -> Self {
        Self { origin: floor + 0.2993, spacing, occupied: 0, face: None, mixed_faces: false }
    }

    fn cover(&mut self, low: f32, high: f32, distance: f32, face: Ladder, stationary: bool) {
        if self.mixed_faces { return; }
        let mut occupied = 0;
        for k in 4..=20 {
            let y = self.origin + k as f32 * self.spacing;
            if low <= y && y <= high { occupied |= 1 << k; }
        }
        if occupied == 0 { return; }
        if !stationary || self.face.is_some_and(|(first, f)| first != distance || f.toward != face.toward) {
            self.mixed_faces = true;
            return;
        }
        self.face = Some((distance, face));
        self.occupied |= occupied;
    }

    fn ladder(self) -> Option<Ladder> {
        // The narrow opening has a solid sample immediately above and below it.
        // This excludes the outside of a single slab and leaves widely spaced
        // rungs to the separate ladder test.
        let holes = (self.occupied << 1) & !self.occupied & (self.occupied >> 1);
        if self.mixed_faces || holes == 0 { None } else { self.face.map(|(_, f)| f) }
    }
}

// climb-attach-range: the last sustained distances, from the root to the face.
// The next 0.025-stud sample failed, or 0.050 on the R15 truss. Approaching
// from either side of the threshold gave the same settled state.
pub(super) fn reach(r15: bool, truss: bool) -> f32 {
    let held = match (r15, truss) {
        (false, false) => 0.675, (false, true) => 1.025,
        (true, false) => 1.175, (true, true) => 1.800,
    };
    held + 0.000001 // Include the measured endpoint in the open ray segment.
}

pub(super) fn find(step: &Step<'_>, body: BodyId, footprint: &Footprint, clearance: f32, r15: bool, sensor: Sensor, sample_floor: Option<f32>) -> Option<Ladder> {
    let centre = footprint.centre;
    let look = centre - footprint.back * footprint.front;
    let bottom = centre.y - clearance;
    let top = centre.y + footprint.half.y;
    let lo = centre.min(look).with_y(bottom);
    let hi = centre.max(look).with_y(top);
    let spacing = clearance / 21.0;
    let mut samples = sample_floor.map(|floor| WallSamples::new(floor, spacing));
    let mut truss = None;
    let mut below = None;
    let mut above = None;
    step.visit_geometry(body, lo, hi, |piece| {
        if !sensor.allows(piece) { return; }
        let Shape::Box { half } = &piece.shape else { return };
        let axes = piece.pose.rot;
        let height = axes.x_axis.y.abs() * half.x + axes.y_axis.y.abs() * half.y + axes.z_axis.y.abs() * half.z;
        if height < 0.00002 { return; }
        let truss_part = step.state.dom.at(piece.part).class == sensor.truss;
        let direction = -footprint.back * if truss_part { footprint.front } else { reach(r15, false) };
        let mid = piece.pose.pos.y;
        let y = centre.y.clamp(mid - height + 0.00001, mid + height - 0.00001);
        let hit = floor::ray(&piece.shape, axes.transpose() * (centre.with_y(y) - piece.pose.pos), axes.transpose() * direction);
        let Some((distance, normal)) = hit else { return };
        let normal = axes * normal;
        if normal.y.abs() > 0.5 { return; }
        let toward = Vec3::new(-normal.x, 0.0, -normal.z).normalize_or_zero();
        let face = Ladder { body: piece.body, toward };
        if !truss_part && let Some(s) = &mut samples {
            let fixed = axes.y_axis.y.abs() == 1.0 && step.inverse_mass(piece.body) == 0.0
                && step.velocities(piece.body) == (Vec3::ZERO, Vec3::ZERO);
            s.cover(mid - height, mid + height, distance, face, fixed);
        }
        if truss_part {
            truss = Some(face);
        } else if height < footprint.half.y && mid + height > bottom && mid - height < top {
            let entry = (mid, height, face);
            let pivot = (bottom + top) * 0.5;
            if mid <= pivot && below.is_none_or(|(old, _, _)| mid > old) { below = Some(entry); }
            if mid > pivot && above.is_none_or(|(old, _, _)| mid < old) { above = Some(entry); }
        }
    });
    truss.or_else(|| {
        let ((lower, lower_half, low), (upper, upper_half, high)) = (below?, above?);
        let gap = upper - upper_half - (lower + lower_half);
        // On the tall-root control, nominally flush slabs could have a three-microstud
        // gap from size/position rounding. A gap narrower than the station spacing
        // on a static R6 wall must contain a sample before it can act as an opening.
        let narrow_wall = !r15 && gap < spacing && step.inverse_mass(low.body) == 0.0 && step.inverse_mass(high.body) == 0.0;
        (upper - lower <= 2.0 * footprint.half.y + 0.0001 && gap > 0.0 && !narrow_wall
            && low.toward.dot(high.toward) > 0.99).then_some(low)
    }).or_else(|| samples.and_then(WallSamples::ladder))
}
