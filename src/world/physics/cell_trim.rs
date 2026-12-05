//! Studio 0.749 zz-probe/twin-clock (CORE-O, residues 0-3, gravity 0): a 4-stud cube stepping at 60 Hz and a 1-stud cube
//! stepping at 120 Hz fly together along x, 1 to 20 studs apart in z. While they share an eight-stud contact cell, a
//! body's last step of the frame (the one whose pose is published) that holds the other body's start inside the frame
//! keeps its impulse, but its pose stops at that start and the rest of the step is lost. At residues 0 and 3 the big cube
//! advances half its velocity's distance a frame. On the birth frame at residue 0 the small cube's last step (ticks 2-4)
//! loses tick 3 to the big cube's last 240 Hz tick; at residue 1 its middle step (ticks 1-3) holds the big cube's tick 2
//! and loses nothing, so an earlier step is never trimmed. With several mate starts inside the step, the pose stops at
//! the latest: a newborn's 240 Hz ticks cost a 60 Hz neighbour one tick (EVENTS-O's TRIAGE-O newborn probes). The cell
//! test is the broadphase's padded one (`broad::contact_cells`) on each step's own swept bounds: the stepping body's from
//! its step start, the mate's over the step it starts. Lanes 1, 3 and 6 studs apart couple on frames 2-17 and 22-25 and
//! part as their x cells drift apart; 10 and 20 never couple; residues 1 and 2 never lose a tick after the birth frame.
//! AERO-O's fluid-forces/plate-glide (a fluid plate beside a drag-free twin) is the same loss (1.54 -> 0.25 studs).
//! Bodies whose flight prediction is published (not in contact, constrained or driven) take part, as trimmed and as
//! mates; a contact body's starts are untested. REE_NEXTGEN_CELL_TRIM=0 turns it off.
use std::ops::Range;
use glam::{Mat3, Quat, Vec3};
use super::{body::{Bodies, BodyId}, broad, gravity::Motion};

pub(super) fn enabled() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("REE_NEXTGEN_CELL_TRIM").is_none_or(|v| v != "0"))
}

/// One flight step: its first tick and width in fine ticks, its displacement from the frame-start pose when it starts,
/// and the velocity and angular velocity it moves at.
#[derive(Clone, Copy)]
struct Step { at: usize, width: usize, before: Vec3, velocity: Vec3, spin: Vec3 }

impl Step {
    fn reach(self) -> Vec3 { self.velocity * (self.width as f32 / 240.0) }
}

struct Flight { id: BodyId, lo: Vec3, hi: Vec3, steps: Range<usize>, cells: (Vec3, Vec3) }

impl Flight {
    /// The cells of the body's bounds swept over one step.
    fn step_cells(&self, step: Step) -> (Vec3, Vec3) {
        let (from, to) = (step.before, step.before + step.reach());
        broad::contact_cells(self.lo + from.min(to), self.hi + from.max(to))
    }
}

fn share(a: (Vec3, Vec3), b: (Vec3, Vec3)) -> bool { a.0.cmple(b.1).all() && b.0.cmple(a.1).all() }

/// This frame's free-flight steps, logged as prepare predicts them.
#[derive(Default)]
pub(super) struct CellTrim {
    flights: Vec<Flight>,
    steps: Vec<Step>,
    open: usize,
    broken: bool,
}

impl CellTrim {
    pub fn clear(&mut self) {
        self.flights.clear();
        self.steps.clear();
    }

    pub fn begin(&mut self) {
        self.open = self.steps.len();
        self.broken = false;
    }

    /// A step starts at `at`; `velocity` and `spin` are what the previous step left. A step that rewinds the one before it
    /// (a rate change inside the frame) leaves the body out.
    pub fn step(&mut self, at: usize, width: usize, overlap: usize, velocity: Vec3, spin: Vec3) {
        let before = match self.steps[self.open..].last_mut() {
            Some(previous) => {
                previous.velocity = velocity;
                previous.spin = spin;
                previous.before + previous.reach()
            }
            None => Vec3::ZERO,
        };
        self.broken |= overlap > 0;
        self.steps.push(Step { at, width, before, velocity: Vec3::ZERO, spin: Vec3::ZERO });
    }

    pub fn finish(&mut self, id: BodyId, bounds: Option<(Vec3, Vec3)>, motion: &Motion) {
        let steps = self.open..self.steps.len();
        let Some((lo, hi)) = bounds.filter(|(lo, hi)| !self.broken && !steps.is_empty() && lo.is_finite() && hi.is_finite()) else {
            self.steps.truncate(self.open);
            return;
        };
        let last = &mut self.steps[steps.end - 1];
        last.velocity = motion.linear;
        last.spin = motion.omega;
        self.flights.push(Flight { id, lo, hi, steps, cells: (Vec3::ZERO, Vec3::ZERO) });
    }

    /// Trims the published flight of every body whose step holds a cell-mate's start before the frame's `end`.
    pub fn apply(&mut self, bodies: &mut Bodies, end: usize) {
        let mut flights = std::mem::take(&mut self.flights);
        flights.retain(|f| {
            let m = &bodies.meta[f.id];
            bodies.live(f.id) && m.prepared && !m.held && !(m.contact || m.constrained || m.rate_link.has_source())
        });
        if flights.len() >= 2 {
            for f in &mut flights {
                let (mut lo, mut hi) = (Vec3::INFINITY, Vec3::NEG_INFINITY);
                for &step in &self.steps[f.steps.clone()] {
                    let cells = f.step_cells(step);
                    (lo, hi) = (lo.min(cells.0), hi.max(cells.1));
                }
                f.cells = (lo, hi);
            }
            flights.sort_unstable_by(|a, b| a.cells.0.x.total_cmp(&b.cells.0.x));
            // The ticks a body's last step keeps (0: the whole step).
            let mut cut = vec![0; self.steps.len()];
            for (i, a) in flights.iter().enumerate() {
                for b in &flights[i + 1..] {
                    if b.cells.0.x > a.cells.1.x { break; }
                    if a.id == b.id || !share(a.cells, b.cells) || bodies.meta[a.id].world != bodies.meta[b.id].world { continue; }
                    self.cut(a, b, end, &mut cut);
                    self.cut(b, a, end, &mut cut);
                }
            }
            for f in &flights {
                let (mut linear, mut angular) = (Vec3::ZERO, Vec3::ZERO);
                for k in f.steps.clone() {
                    if cut[k] == 0 { continue; }
                    let step = self.steps[k];
                    let lost = (step.width - cut[k]) as f32 / 240.0;
                    linear += step.velocity * lost;
                    angular += step.spin * lost;
                }
                if linear == Vec3::ZERO && angular == Vec3::ZERO { continue; }
                let motion = &mut bodies.meta[f.id].predicted;
                motion.moved -= linear;
                if let Some(position) = motion.single_position.as_mut() { *position -= linear; }
                if angular != Vec3::ZERO {
                    // As flight_steps rewinds a span a faster step cuts short.
                    let back = Quat::from_scaled_axis(-angular);
                    motion.turn = (back * motion.turn).normalize();
                    if let Some(rotation) = motion.rotation.as_mut() { *rotation = Mat3::from_quat(back) * *rotation; }
                }
            }
        }
        flights.clear();
        self.flights = flights;
        self.steps.clear();
    }

    /// The latest tick inside `a`'s last step, before `end`, where `b` starts a step that shares its cells.
    fn cut(&self, a: &Flight, b: &Flight, end: usize, cut: &mut [usize]) {
        let k = a.steps.end - 1;
        let step = self.steps[k];
        for &mate in &self.steps[b.steps.clone()] {
            if mate.at <= step.at || mate.at >= step.at + step.width || mate.at >= end { continue; }
            let offset = mate.at - step.at;
            if offset > cut[k] && share(a.step_cells(step), b.step_cells(mate)) { cut[k] = offset; }
        }
    }
}

#[cfg(test)]
mod tests {
    use crate::{Engine, Options, PhysicsSolver, RunContext, world::tests::run};

    #[test]
    fn nextgen_free_part_loses_the_pose_past_a_cell_mates_start() {
        // Studio 0.749 zz-probe/twin-clock, lane g6 (CORE-O): gravity 0, a 4-stud cube (60 Hz at 60 stud/s) and a 1-stud
        // cube (120 Hz) fly at (60, 0, 0) with 6 studs between them in z, in one eight-stud cell. At residue 0 the big
        // cube's 60 Hz step spans the small cube's start on tick 2: its velocity stays 60, and its pose stops at that
        // tick, half a stud a frame on frames 2-17. On the birth frame the small cube's last step (ticks 2-4) loses tick 3
        // to the big cube's last 240 Hz tick (0.75). At residue 1 the small cube's middle birth step (ticks 1-3) holds the
        // big cube's tick 2 and loses nothing (1.25, as alone), and later frames lose nothing. At residue 2 the small cube
        // starts on the big one's start. A big cube alone flies a stud a frame.
        let expected: [(u8, f32, f32, f32); 3] = [(0, 1.0, 0.75, 0.5), (1, 1.75, 1.25, 1.0), (2, 1.5, 1.0, 1.0)];
        for (residue, born_big, born_small, big) in expected {
            let engine = Engine::new(Options { physics: true, physics_solver: Some(PhysicsSolver::NextGeneration),
                mode: "play".into(), run_context: RunContext::Server, local_player: false, ..Options::default() }).unwrap();
            let vm = mlua::Lua::new();
            crate::lua::start(&vm, &engine).unwrap();
            super::super::set_test_clock(&engine, Some(residue), None);
            run(&vm, &engine, r#"
                workspace.Gravity = 0
                for _, item in {{"Big", 4, 0}, {"Small", 1, 8.5}, {"Solo", 4, 400}} do
                    local name, side, z = table.unpack(item)
                    local p = Instance.new("Part")
                    p.Name, p.Size, p.Position = name, Vector3.one * side, Vector3.new(0, 50, z)
                    p.Parent = workspace
                    p.AssemblyLinearVelocity = Vector3.new(60, 0, 0)
                end
            "#);
            crate::scheduler::step(&vm, &engine, Some(1.0 / 60.0)).unwrap();
            run(&vm, &engine, &format!(r#"
                for name, want in {{Big = {born_big}, Small = {born_small}, Solo = {born_big}}} do
                    local x = workspace[name].Position.X
                    assert(math.abs(x - want) < 1e-4, string.format("residue {residue} birth frame: %s at %.6f", name, x))
                end
            "#));
            for frame in 2..=12 {
                run(&vm, &engine, r#"for _, p in workspace:GetChildren() do if p:IsA("Part") then p:SetAttribute("PriorX", p.Position.X) end end"#);
                crate::scheduler::step(&vm, &engine, Some(1.0 / 60.0)).unwrap();
                run(&vm, &engine, &format!(r#"
                    for name, want in {{Big = {big}, Small = 1, Solo = 1}} do
                        local p = workspace[name]
                        local moved = p.Position.X - p:GetAttribute("PriorX")
                        assert(math.abs(moved - want) < 1e-4, string.format("residue {residue} frame {frame}: %s moved %.6f", name, moved))
                        assert(p.AssemblyLinearVelocity == Vector3.new(60, 0, 0), name)
                    end
                "#));
            }
        }
    }
}
