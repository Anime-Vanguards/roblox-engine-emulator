use glam::{Mat3, Quat};
use super::super::rows::Row;
use super::{Pair, Rows, angle, position};

#[derive(Clone, Copy, PartialEq)]
pub(super) enum Drive {
    Free,
    Motor { velocity: f32, effort: f32, acceleration: f32 },
    Servo { goal: f32, effort: f32, speed: f32, response: f32 },
}

#[derive(Clone, Copy, PartialEq)]
pub(super) struct Limits {
    pub lower: f32,
    pub upper: f32,
    pub restitution: f32,
}

fn wrapped(angle: f32) -> f32 {
    if angle.abs() <= std::f32::consts::PI { angle }
    else { (angle + std::f32::consts::PI).rem_euclid(std::f32::consts::TAU) - std::f32::consts::PI }
}

impl Limits {
    fn value(&self, at: &Coordinate) -> f32 {
        if at.angular {
            let mid = 0.5 * (self.lower + self.upper);
            mid + wrapped(at.value - mid)
        } else { at.value }
    }

    pub fn emit(&self, at: &Coordinate, pair: &Pair, rows: &mut Rows<'_>) {
        if at.angular && self.upper - self.lower >= std::f32::consts::TAU { return; }
        let value = self.value(at);
        if self.upper == self.lower {
            let mut row = at.row;
            row.position_target = Some(pair.correction(value - self.lower, at.angular));
            rows.push(row);
        } else if value >= self.upper {
            Self::stop(at, pair, value - self.upper, 1.0, self.restitution, rows);
        } else if value <= self.lower {
            Self::stop(at, pair, self.lower - value, -1.0, self.restitution, rows);
        }
    }

    pub fn stop(at: &Coordinate, pair: &Pair, excess: f32, sign: f32, restitution: f32, rows: &mut Rows<'_>) {
        let mut row = at.row;
        // Studio 0.747, servo-and-stops: rebounds on either rotated stop were
        // 0.49998–0.50000 of approach speed at restitution .5. In driven-joints
        // the hinge rested at 30.294 degrees and the slider at 1.00000072 stud.
        row.target = -sign * restitution * (sign * pair.velocity(&row)).max(0.0);
        if sign > 0.0 { row.max_impulse = 0.0; } else { row.min_impulse = 0.0; }
        row.position_target = Some(if at.angular {
            // Studio 0.747, servo-and-stops: the sine of the error beyond one degree
            // predicted twelve held-out hinge corrections within 4.52e-6 rad. The
            // cylindrical stop, socket cone and twist, and universal cone follow it too.
            let error = (excess - 1.0_f32.to_radians()).clamp(0.0, std::f32::consts::FRAC_PI_2);
            pair.angular_correction(-sign * 0.999331 * error.sin())
        } else {
            // Studio 0.747, rotated prismatic stops: an overrun of 0.03333 stud
            // rebounded without pose correction. After subtracting 0.05 stud,
            // two independent captures recovered 0.699216 and 0.699230 of the excess.
            -sign * 0.69922 * (excess - 0.05).max(0.0) / pair.dt
        });
        rows.push(row);
    }
}

pub(super) struct Coordinate {
    pub row: Row,
    pub value: f32,
    pub angular: bool,
}

impl Coordinate {
    pub fn slide(pair: &Pair) -> Self {
        Self { row: pair.rail_row(pair.frames[0].rot.x_axis), value: position(pair.frames), angular: false }
    }

    pub fn angle(pair: &Pair, reference: Mat3) -> Self {
        Self { row: pair.angular(reference.x_axis), value: angle(reference, pair.frames[1].rot), angular: true }
    }

    pub fn twist(pair: &Pair) -> Self {
        let [a, b] = pair.frames.map(|frame| frame.rot);
        let rotation = Quat::from_mat3(&(a.transpose() * b));
        let value = wrapped(2.0 * rotation.x.atan2(rotation.w));
        // Studio 0.747, articulation-frames: the isolated lower twist impact at
        // frame 35 changed spin by (2.523,-0.279,1.341), along Attachment1.X.
        Self { row: pair.angular(b.x_axis), value, angular: true }
    }

    pub fn drive(&self, pair: &Pair, drive: Drive, limits: Option<Limits>, rows: &mut Rows<'_>) {
        let mut row = self.row;
        let speed = pair.velocity(&row);
        let (command, effort) = match drive {
            Drive::Free => (0.0, 0.0),
            Drive::Motor { velocity, effort, acceleration } => {
                // Studio 0.747, driven-joints: a 1.5 acceleration cap gave 1.49999
                // in both units. Two free cubes share a 4 rad/s command as -2,+2.
                let delta = acceleration * pair.dt;
                (speed + (velocity - speed).clamp(-delta, delta), effort)
            }
            Drive::Servo { goal, effort, speed: maximum, response } => {
                let mut error = match limits {
                    Some(bounds) => goal.clamp(bounds.lower, bounds.upper) - bounds.value(self),
                    None if self.angular => wrapped(goal - self.value),
                    None => goal - self.value,
                };
                let mut command = speed;
                // Studio 0.747, driven-joints: four 1/240-s controller updates
                // predicted both R=45 servos within 0.00080% RMS acceleration.
                // The physical step advances at the final command.
                let h = pair.dt / pair.ticks as f32;
                for _ in 0..pair.ticks {
                    let acceleration = 0.25 * response * response * error - response * command;
                    error += h * command;
                    command += h * acceleration;
                }
                (command.clamp(-maximum, maximum), effort)
            }
        };
        if effort > 0.0 {
            let budget = effort * pair.dt;
            row.min_impulse = -budget;
            row.max_impulse = budget;
            row.target = command;
            rows.push(row);
        }
        if let Some(bounds) = limits { bounds.emit(self, pair, rows); }
    }
}
