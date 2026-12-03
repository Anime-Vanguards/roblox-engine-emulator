use super::{Coordinate, Inputs, Limits, Pair, Drive, Rows};

// Studio 0.747, driven-joints: a 4 rad/s axial launch survives, while the
// perpendicular spin vanishes. An accumulated 231.351 degrees reads -128.649.
#[derive(Clone, Copy, PartialEq)]
pub(super) struct Hinge {
    drive: Drive,
    stops: Option<Limits>,
}

impl Hinge {
    pub fn limits_enabled(&self) -> bool { self.stops.is_some() }

    pub fn read(input: &Inputs<'_>) -> Self {
        Self { drive: input.drive(input.keys.hinge, true), stops: input.limits(input.keys.hinge_stops, true) }
    }

    pub fn emit(&self, pair: &Pair, rows: &mut Rows<'_>) {
        pair.pin(rows);
        let reference = pair.frames[0].rot;
        pair.align_axis(reference, rows);
        if self.drive != Drive::Free || self.stops.is_some() {
            let axis = Coordinate::angle(pair, reference);
            axis.drive(pair, self.drive, self.stops, rows);
        }
    }
}
