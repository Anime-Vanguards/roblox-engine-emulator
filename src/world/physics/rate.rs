use super::rows::Clock;

/// The linear speed grade of an independently driven assembly. Keep it across callbacks so
/// a reversal near the target does not immediately cancel a promotion.
#[derive(Default)]
pub(super) struct DrivenRate {
    pub ceiling: Option<usize>,
    stride: usize,
    next_tick: usize,
    hold_until: usize,
    birth_boundary: Option<usize>,
}

impl DrivenRate {
    pub fn clock(&self, mut clock: Clock) -> Clock {
        if self.ceiling.is_some_and(|limit| limit > 0) && let Some(change) = &mut clock.rate_change
            && self.birth_boundary == Some(change.tick) {
            // The first step was fine. A driven body can join its half-step grid
            // before a slow free body reaches its first coarse boundary.
            change.before = clock.stride;
        }
        clock
    }

    pub fn select(&mut self, clock: Clock, tick: usize, cold: bool, want: usize, limit: usize) -> usize {
        let phase = clock.rate_change.map_or(0, |change| change.tick);
        if cold {
            self.stride = 1;
            self.hold_until = 0;
            self.birth_boundary = clock.rate_change.map(|change| change.tick);
        } else {
            if self.stride == 0 || self.next_tick != tick {
                self.stride = clock.stride;
                self.hold_until = 0;
            }
            let want = want.min(limit);
            if tick.wrapping_sub(phase).is_multiple_of(want) && (want <= self.stride || tick >= self.hold_until) {
                if want < self.stride { self.hold_until = tick.saturating_add(60); }
                self.stride = want;
            }
        }
        self.next_tick = tick.wrapping_add(1);
        self.stride = self.stride.min(limit);
        self.stride
    }
}
