use glam::Vec3;
use super::{Inputs, Pair, Rows, cross_axis};

#[derive(Clone, Copy, PartialEq)]
pub(super) struct Universal {
    cone: Option<(f32, f32)>,
}

impl Universal {
    pub fn read(input: &Inputs<'_>) -> Self { Self { cone: input.cone(input.keys.max_angle) } }

    pub fn emit(&self, pair: &Pair, rows: &mut Rows<'_>) {
        pair.pin(rows);
        let a = pair.frames[0].rot;
        let b = pair.frames[1].rot;
        // Studio 0.747, joint-axes: Y and Z secondaries block the entire
        // 4 rad/s X launch; around Y the first sample retains 3.984 rad/s.
        let secondary = a.y_axis;
        // Studio 0.747 universal-axis-selection: at a measured sine of 0.99963e-4
        // the world reference applies, and at 1.00020e-4 the separation cross applies.
        let (axis, separation) = cross_axis(secondary, b.y_axis, 1e-4, || {
            // At X=.58 the four transverse directions gave Z, X, X, X as
            // references. All 20 equal-component arms in universal-axis-ties
            // chose Z when X tied for largest magnitude. Opposed axes use the
            // same reference and reverse their turn through the angle error.
            let size = secondary.abs();
            let normal = if size.x >= size.y && size.x >= size.z { Vec3::Z.cross(secondary) }
                else { secondary.cross(Vec3::X) };
            normal.try_normalize().unwrap_or(-a.z_axis)
        });
        pair.lock_universal_angle(axis, separation - std::f32::consts::FRAC_PI_2, rows);
        if let Some((angle, bounce)) = self.cone {
            pair.cone(angle, bounce, rows);
        }
    }
}
