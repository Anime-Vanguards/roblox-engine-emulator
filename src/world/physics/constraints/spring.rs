use super::{Pair, Rows};
use super::distance::{Gains, upper_stop};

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
            // TEMP candidate (REE_B_EXP_STICKY_AT_BOUND): COVERAGE-O's constraint-props/spring-stop-* (Studio 0.749): a weight born at
            // exactly MinLength is held for 150 frames although gravity and the spring pull it away; born at 1.99 it creeps out
            // and falls, born at 2.01 it falls at once. So the stop pulls only when the length sits on the bound.
            let at_bound = std::env::var_os("REE_B_EXP_STICKY_AT_BOUND").is_some() && length == lower;
            stop.min_impulse = if at_bound || std::env::var_os("REE_B_EXP_STICKY_STOP").is_some() { f32::NEG_INFINITY } else { 0.0 };
            stop.error = Some(0.7 * (length - lower + 0.05).min(0.0));
        } else if length >= upper {
            stop.block = 2;
            stop = upper_stop(stop, 0.7 * (length - upper - 0.05).max(0.0), 0.0);
            if std::env::var_os("REE_B_EXP_STICKY_STOP").is_some() { stop.min_impulse = f32::NEG_INFINITY; }
        } else { return; }
        rows.push(stop);
    }
}
