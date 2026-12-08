use super::{Pair, Rows};
use super::distance::{Gains, idle_limit, idle_limits_on, upper_stop};

/// REE_SPRING_STOP_WARM=0: a spring's length stop starts every solve from zero force, as before.
fn warm_stops() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    crate::env_track::cached(crate::env_track::Key::REE_SPRING_STOP_WARM, &ON, |value| value != Some("0"))
}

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
        // An engaged stop that held on the last solve starts from that force, as a taut rope and a torsion stop do: in
        // solver-probes/spring-travel-preload (Studio 0.749) a pair born 0.25 stud inside MinLength and closing at 2 stud/s
        // ends the first fine solve with 7.7333 on the stop, and the second solve's seven velocity iterates match Studio's
        // to 7 digits from that seed (1.2699e-4 .. 1.7513e-4 inertial; from zero 1.4e-7 .. 6.8e-6).
        stop.warm_start_normal = warm_stops();
        rows.push(stop);
    }
}
