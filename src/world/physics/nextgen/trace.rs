//! The solver trace: with `REE_PHYSICS_SOLVER_TRACE=<file>`, every island step appends one JSON line with the quantities
//! Roblox's own trace logs (`DFFlagDebugSimPrimalConvergenceLogging` / `ObjectiveLogging`): dt, bodies, rows, budgets, the
//! linear solver and its iterations, the KKT residuals and the objective terms per dual iteration, and the step's end.
//! It changes no result.
use std::io::Write as _;
use super::{Eq, Kind, Local, FIXED};

#[derive(Clone, Copy)]
pub(super) enum Solver { BlockDiagonal, TwoBody, Pcr, PcrSimd }

impl Solver {
    fn name(self) -> &'static str {
        match self {
            Self::BlockDiagonal => "Direct_BlockDiagonal",
            Self::TwoBody => "Direct_TwoBody",
            Self::Pcr => "Iterative_PCR",
            Self::PcrSimd => "Iterative_PCR_SIMD",
        }
    }
}

pub(super) struct Trace {
    out: std::io::BufWriter<std::fs::File>,
}

impl Trace {
    pub fn from_environment() -> Option<Self> {
        let path = std::env::var_os("REE_PHYSICS_SOLVER_TRACE")?;
        let file = std::fs::OpenOptions::new().create(true).append(true).open(path).ok()?;
        Some(Self { out: std::io::BufWriter::new(file) })
    }

    pub fn write(&mut self, mut step: serde_json::Value, solve: u64) {
        step["solve"] = solve.into();
        let _ = writeln!(self.out, "{step}");
    }

    pub fn flush(&mut self) { let _ = self.out.flush(); }
}

pub(super) struct Step {
    value: serde_json::Value,
    its: Vec<serde_json::Value>,
}

fn json(x: f64) -> serde_json::Value {
    serde_json::Number::from_f64(x).map_or(serde_json::Value::Null, serde_json::Value::Number)
}

impl Step {
    #[allow(clippy::too_many_arguments)]
    pub fn new(frame: u64, phase: u8, island: usize, dt: f64, bodies: usize, eqs: &[Eq], masses: &[f64], al: usize, linear: usize) -> Self {
        let mut rows = [0usize; 3];
        let mut constraints = 0;
        for eq in eqs {
            if eq.angular { rows[1] += 1 } else { rows[0] += 1 }
            if eq.kind == Kind::Normal { rows[2] += 1; constraints += 1; }
        }
        constraints += eqs.iter().filter(|eq| eq.joint).count();
        let total: f64 = masses.iter().sum();
        let value = serde_json::json!({
            "solver": "nextgen", "phase": phase, "f": frame, "island": island, "dt": dt, "bodies": bodies, "constraints": constraints,
            "rows": { "linear": rows[0], "angular": rows[1], "unilateral": rows[2] },
            "mass": { "total": total, "min": masses.iter().copied().fold(f64::INFINITY, f64::min), "max": masses.iter().copied().fold(0.0, f64::max) },
            "stages": { "velocity": { "budgets": { "al": al, "newton": 1, "linear": linear } } },
        });
        Self { value, its: Vec::with_capacity(al) }
    }

    #[allow(clippy::too_many_arguments)]
    pub fn iteration(&mut self, al: usize, (stationarity, feasibility): (f64, f64), (iterations, residual, gradient): (usize, f64, f64),
        solver: Solver, before: (f64, f64), after: (f64, f64), error: f64) {
        self.its.push(serde_json::json!({
            "al": al, "kkt": [json(stationarity), json(feasibility)],
            "newton": { "res": json(gradient), "linear_solver": solver.name(), "iterations": iterations, "residual": json(residual) },
            "obj": { "inertial_term_before": json(before.0), "inertial_term_after": json(after.0),
                "constraint_al_before": json(before.1), "constraint_al_after": json(after.1) },
            "error": json(error),
        }));
    }

    pub fn position(&mut self, local: &Local, eqs: &[Eq], shift: &[[f64; 6]], dt: f64) {
        let scale = 1.0 / (dt * dt);
        let mut inertial = 0.0;
        for (l, dx) in shift.iter().enumerate() {
            let a = local.m[l].powf(super::POSITION_EXPONENT);
            inertial += 0.5 * a * (dx[0] * dx[0] + dx[1] * dx[1] + dx[2] * dx[2]);
        }
        let mut before = 0.0;
        let mut after = 0.0f64;
        for eq in eqs.iter().filter(|eq| eq.shift != 0.0) {
            before += 0.5 * eq.shift * eq.shift;
            let mut moved = 0.0;
            for side in 0..2 {
                if eq.local[side] == FIXED { continue; }
                let l = eq.local[side] as usize;
                for c in 0..6 { moved += eq.j[side][c] * shift[l][c]; }
            }
            after = after.max((eq.shift - moved).abs());
        }
        self.value["stages"]["position"] = serde_json::json!({
            "budgets": { "al": 1, "newton": 1 },
            "inertial_term_after": json(inertial * scale), "shift_squared_half": json(before * scale), "max_error_after": json(after),
        });
    }

    pub fn finish(mut self, local: &Local, shift: &[[f64; 6]], dt: f64) -> serde_json::Value {
        let mut speed = 0.0f64;
        let mut correction = 0.0f64;
        let mut displacement = 0.0f64;
        for (l, v) in local.v.iter().enumerate() {
            let s = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt();
            speed = speed.max(s);
            let dx = shift.get(l).copied().unwrap_or([0.0; 6]);
            let c = (dx[0] * dx[0] + dx[1] * dx[1] + dx[2] * dx[2]).sqrt();
            correction = correction.max(c);
            let d = [v[0] * dt + dx[0], v[1] * dt + dx[1], v[2] * dt + dx[2]];
            displacement = displacement.max((d[0] * d[0] + d[1] * d[1] + d[2] * d[2]).sqrt());
        }
        self.value["stages"]["velocity"]["its"] = serde_json::Value::Array(self.its);
        self.value["end"] = serde_json::json!({ "maxSpeed": json(speed), "maxCorr": json(correction), "maxDisp": json(displacement) });
        self.value
    }
}
