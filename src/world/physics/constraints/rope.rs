use super::{Pair, Rows};
use super::distance::upper_stop;

#[derive(Clone, Copy, PartialEq)]
pub(super) struct Winch {
    pub(super) goal: f32,
    pub(super) speed: f32,
    pub(super) force: f32,
    pub(super) response: f32,
}

impl Winch {
    pub fn running(self, length: f32) -> bool { self.speed > 0.0 && self.response > 0.0 && self.goal != length }

    fn gain(self, dt: f32) -> f32 {
        // At response 45 the two 0.749 slack-winch takes give 4.654/s
        // close to target at 60 Hz. At the speed cap the bound moves v*h.
        let r = self.response;
        (r / (3.999246 / (r * dt) + 4.03376 + 0.54 * r * (dt - 1.0 / 240.0).max(0.0))).min(dt.recip())
    }

    pub fn advance(self, length: &mut f32, dt: f32) -> f32 {
        let error = self.goal - *length;
        let speed = (self.gain(dt) * error).clamp(-self.speed, self.speed);
        *length += (speed * dt).clamp(error.min(0.0), error.max(0.0));
        speed
    }

    pub fn pulls(self) -> bool { self.force > 0.0 }
}

pub(super) fn emit(pair: &Pair, rows: &mut Rows<'_>, limit: f32, restitution: f32, winch: Option<Winch>, winch_speed: f32) {
    let Some((length, axis)) = pair.length_axis() else { return };
    if length < limit { return; }
    let mut row = pair.point(axis);
    row.warm_start_normal = true;
    if let Some(motor) = winch {
        if !motor.pulls() { return; }
        // In the 0.749 slack-winch free pairs, the residual speed after
        // a catch is (250/251)^27 / 251 times the previous speed change.
        let target = (winch_speed + motor.gain(pair.dt) * (limit - length)).max(-motor.speed);
        row = upper_stop(row, 0.0, target);
        row.max_impulse = motor.force * pair.dt;
        row.error = None;
    } else {
        // In rope-catch, either density removed 20/21 of the outward speed
        // on the first passive velocity iteration, beginning at contact.
        row.penalty_scale = Some(20.0);
        let target = -restitution * pair.velocity(&row).max(0.0);
        row = upper_stop(row, (length - limit - 0.05).max(0.0), target);
        // The position iteration removes 2/3 of the excess over the allowance.
        row.position_penalty_scale = Some(2.0);
        // Studio 0.749 rope-length-during-fall recovers 4.24685 studs
        // across four fine solves after the bound changes from 30 to 8.
        row.position_cap = Some(f32::INFINITY);
    }
    rows.push(row);
}
