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
        // With parallel secondaries the first articulation-frames sample
        // rotated toward A0.X (body quaternion z = -0.10258 and -0.12740).
        let (axis, separation) = cross_axis(a.y_axis, b.y_axis, -a.z_axis);
        pair.lock_universal_angle(axis, separation - std::f32::consts::FRAC_PI_2, rows);
        if let Some((angle, bounce)) = self.cone {
            pair.cone(angle, bounce, rows);
        }
    }
}
