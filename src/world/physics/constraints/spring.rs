use super::{Pair, Rows};
use super::distance::{Gains, idle_limit, idle_limits_on, upper_stop};

pub(super) fn emit(pair: &Pair, rows: &mut Rows<'_>, rest: f32, gains: Gains, travel: Option<[f32; 2]>) {
    let Some((length, axis)) = pair.length_axis() else { return };
    let row = pair.point(axis);
    let bounded = travel.map_or(length, |[lower, upper]| length.clamp(lower, upper));
    // In spring-travel-preload the elastic force holds at the bound while
    // damping continues to vary with the two ends' relative velocity.
    let mut force = row;
    force.clamped_extension = length != bounded;
    gains.emit(force, bounded - rest, rows);
    if let Some([lower, upper]) = travel {
        // The stationary lower-stop arm in springs-and-lengths recovers from
        // 1 to 2.93360949 studs in four fine solves against a three-stud bound.
        let mut stop = row;
        stop.position_cap = Some(f32::INFINITY);
        if length <= lower {
            stop.block = 1;
            // COVERAGE-O's constraint-props/spring-stop-* (Studio 0.749, NextGen): a weight born at exactly MinLength is
            // held for 150 frames although gravity and the spring pull it away; born at 1.99 it creeps out and falls, born
            // at 2.01 it falls at once. So the stop also pulls while the length sits on the bound (spring-length-limits
            // 3.36 and spring-stop-free-above-min 3.56 studs to exact).
            let at_bound = pair.next_generation && length == lower;
            stop.min_impulse = if at_bound { f32::NEG_INFINITY } else { 0.0 };
            stop.error = Some(0.7 * (length - lower + 0.05).min(0.0));
        } else if length >= upper {
            stop.block = 2;
            stop = upper_stop(stop, 0.7 * (length - upper - 0.05).max(0.0), 0.0);
        } else {
            // Studio 0.749 keeps the stop's row between the limits too: a limited spring is 2 constraints with 2 linear rows
            // on every solve (constraint-props/spring-stop-inactive, spring-stop-outside).
            if pair.next_generation && idle_limits_on() { rows.push(idle_limit(stop, 1)); }
            return;
        }
        rows.push(stop);
    }
}
