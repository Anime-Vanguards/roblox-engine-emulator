#!/usr/bin/env node
// Repeats r-engine's NextGen velocity stage for one island step offline, in float64, from the input r-engine's solver trace
// records on its row-listed steps, so a rule can be changed and re-solved without a Rust build.
//
//   node tools/physics/replay.mjs <r-engine-trace.jsonl> [--solve n] [--frame f] [--island i] [--tol 1e-9] [--studio <take.flog>]
//     [--studio-tol 1e-6] [--rule <module.mjs>] [--quiet] [--json | --json=<file>]
//
// The trace: R_ENGINE_PHYSICS_SOLVER_TRACE=<file> with R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS=<n> (and R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS_FROM=
// <frame>) lists every row of n island steps, and each such step carries `replay` (trace.rs `Step::replay`): the bodies'
// masses and velocities, every row as the solve sees it after its penalties and pivot linearization, the pivots and
// distance rows that relinearize every iterate, and the switches the stage reads. The replay starts there and runs the
// dual loop of `NextGen::solve_island` (mod.rs): the distance rows' first update, the slack exit, one Newton step per dual
// iteration (`newton`: the active set in `evaluate`, a dense Cholesky for one or two bodies, block-Jacobi PCR over 6x6
// blocks for three or more, Direct_BlockDiagonal per body when no row couples two of them), the pivots' and distance rows'
// step cuts (`Pivot::limit_step`, `distance::step_fraction`), their relinearization at the new iterate, and the dual
// update. Each piece is ported in the Rust operation order, so a faithful replay matches r-engine to the last bits or so
// (Math.hypot may differ from the C library's hypot by an ulp).
//
// Checked per dual iteration against the step's logged rows (`its[k].rows`: each row's signed residual Jv − target + αμ
// and multiplier after the dual update), and at the end against `end.maxSpeed` (the largest linear speed the velocity
// stage leaves), the objective terms, KKT residuals and error; PCR iteration counts are printed beside them. Exit 1 when
// a difference exceeds --tol (default 1e-9) relative to the largest logged value of that quantity in that iteration
// (floor 1e-12), 2 on a usage or input error (a step whose input the replay cannot read counts as one).
//
// With --studio <take.flog[.zst]> (a take traced by `run.mjs capture --solver-trace`), each replayed solve is also paired
// with Studio's solve on its frame (solve-diff.mjs's pairFrame; trace r-engine on the take's own frame schedule with
// `solve-diff.mjs <group/name> --r-engine <exe> --keep <trace>`) and compared as solve-diff compares two solves, the velocity
// stage only: each dual iteration's objective terms side by side (Studio, r-engine's log, replay) and the first differing
// stage. --rule <module.mjs> loads `overrides` (or the default export) for replayStep, so a rule is fitted against
// Studio's solve offline; r-engine's log is then shown but not a check. Exit 1 also when Studio's solve differs or none pairs.
//
// Not covered: a float32 block-diagonal solve (`replay.float32`, Studio's float32 order in float32.rs) is reported and
// skipped. The position stage and the float32 write-back are not part of the velocity stage and are not repeated.
//
// From a script: `replayStep(step, overrides)` takes one parsed trace line and returns the iterates; `compareStep(step,
// result)` checks them against the line's log. `overrides` (all optional):
//   switches          merged over the step's switches (distanceProjector, forceFlat, dualAfterCut, slackExitIterate,
//                     penaltyMax, linearRelative, linearAbsolute)
//   setup(state)      once, before anything is built: change rows (state.rows[i].lo, .hi, .target, .k, ...) or bodies
//   iterate(state, k) at the start of dual iteration k, after the slack exit: change bounds or targets per iterate (the
//                     nominal Hessian is rebuilt after it)
//   evaluate(row, ctx) for a Normal, Bounded, Force or Prescribed row in the Newton step: return { p, h } (impulse and
//                     Hessian weight) to replace the rule, or undefined to keep it. ctx = { state, iteration, index, jv }
//   dual(row, ctx)    the same row's multiplier after the step: return a number to replace the update, or undefined
//   force(row, ctx)   a soft (Kind::Force) row's law: return { p, h, mu }; p and h for the Newton step, mu (default p) for
//                     the multiplier and the KKT force. r-engine's law: free = −(α + k·(Jv − target)), |free| ≤ hi.
//   dense             true: solve every Newton step with the dense Cholesky, whatever the island's size
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { zstdDecompressSync } from "node:zlib";
import { compareSolve, pairFrame, parseREngineTrace, parseStudioTrace } from "./solve-diff.mjs";

export const FIXED = -1;
const DEFAULT_SWITCHES = { distanceProjector: true, forceFlat: true, dualAfterCut: false, slackExitIterate: 2, penaltyMax: 1e9,
	linearRelative: 0.01, linearAbsolute: 0.001 };

// ---------------------------------------------------------------------------------------------------------------------
// Numbers, as Rust computes them.

/** A trace number: JSON numbers as they are, "Infinity", "-Infinity" and "NaN" (trace.rs `exact`) read back; null is NaN. */
export const num = x => (x === null || x === undefined ? NaN : typeof x === "number" ? x : Number(x));

/** f64::max and f64::min: a NaN operand yields the other one. */
export const rmax = (a, b) => (Number.isNaN(a) ? b : Number.isNaN(b) ? a : a >= b ? a : b);
export const rmin = (a, b) => (Number.isNaN(a) ? b : Number.isNaN(b) ? a : a <= b ? a : b);
/** f64::clamp: NaN stays NaN. */
export const clamp = (x, lo, hi) => { if (x < lo) x = lo; if (x > hi) x = hi; return x; };
/** f64::signum: ±1 by the sign bit (so ±0 gives ±1), NaN for NaN. */
export const signum = x => (Number.isNaN(x) ? NaN : x < 0 || Object.is(x, -0) ? -1 : 1);

const add3 = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub3 = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const scale3 = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
const dot3 = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
// glam's DVec3::cross.
const cross3 = (a, b) => [a[1] * b[2] - b[1] * a[2], a[2] * b[0] - b[2] * a[0], a[0] * b[1] - b[0] * a[1]];
const isZero3 = a => a[0] === 0 && a[1] === 0 && a[2] === 0;
const AXES = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];

/** mod.rs `mul3`: a column-major 3x3 times a vector. */
export function mul3(m, v) {
	return [m[0] * v[0] + m[3] * v[1] + m[6] * v[2], m[1] * v[0] + m[4] * v[1] + m[7] * v[2], m[2] * v[0] + m[5] * v[1] + m[8] * v[2]];
}

function dot6(a, b) {
	let s = 0;
	for (let c = 0; c < 6; c++) s += a[c] * b[c];
	return s;
}

/** NextGen::jv: J·v over the row's solved ends. */
export function jv(eq, v) {
	let s = 0;
	for (let side = 0; side < 2; side++) if (eq.local[side] !== FIXED) s += dot6(eq.j[side], v[eq.local[side]]);
	return s;
}

// ---------------------------------------------------------------------------------------------------------------------
// linear.rs

/** linear.rs `step_fraction`: backtrack a Newton direction against work in s², s³, s⁴. */
export function stepFraction(descent, work) {
	if (work[0] === 0 && work[1] === 0 && work[2] === 0) return 1;
	if (!Number.isFinite(descent) || descent <= 0 || !work.every(Number.isFinite)) return 0;
	const [quadratic, cubic, quartic] = work;
	let s = 1;
	for (let i = 0; i <= 40; i++) {
		if (s * (quadratic + s * (cubic + s * quartic)) <= (1 - 0.5 * s) * descent) return s;
		s *= 0.5;
	}
	return 0;
}

function factor(a, n) {
	for (let j = 0; j < n; j++) {
		let d = a[j * n + j];
		for (let k = 0; k < j; k++) d -= a[j * n + k] * a[j * n + k];
		if (d <= 0 || !Number.isFinite(d)) return false;
		d = Math.sqrt(d);
		a[j * n + j] = d;
		for (let i = j + 1; i < n; i++) {
			let s = a[i * n + j];
			for (let k = 0; k < j; k++) s -= a[i * n + k] * a[j * n + k];
			a[i * n + j] = s / d;
		}
	}
	return true;
}

function substitute(a, b, n) {
	for (let i = 0; i < n; i++) {
		let s = b[i];
		for (let k = 0; k < i; k++) s -= a[i * n + k] * b[k];
		b[i] = s / a[i * n + i];
	}
	for (let i = n - 1; i >= 0; i--) {
		let s = b[i];
		for (let k = i + 1; k < n; k++) s -= a[k * n + i] * b[k];
		b[i] = s / a[i * n + i];
	}
}

/** linear.rs `cholesky`: solve the SPD row-major `a` x = b in place (b becomes x); false, b untouched, when not definite. */
export function cholesky(a, b, n) {
	if (!factor(a, n)) return false;
	substitute(a, b, n);
	return true;
}

/** linear.rs `invert6`: a symmetric positive definite 6x6 block's inverse (row-major), exactly symmetric; null if not definite. */
export function invert6(block) {
	const lower = Float64Array.from(block);
	if (!factor(lower, 6)) return null;
	const inverse = new Float64Array(36);
	for (let c = 0; c < 6; c++) {
		const e = new Float64Array(6);
		e[c] = 1;
		substitute(lower, e, 6);
		for (let r = 0; r < 6; r++) inverse[r * 6 + c] = e[r];
	}
	for (let r = 0; r < 6; r++) for (let c = r + 1; c < 6; c++) {
		const m = 0.5 * (inverse[r * 6 + c] + inverse[c * 6 + r]);
		inverse[r * 6 + c] = m;
		inverse[c * 6 + r] = m;
	}
	return inverse;
}

/** linear.rs `dot`: four interleaved partial sums, then the tail. */
export function pcrDot(a, b) {
	const s = [0, 0, 0, 0];
	const chunks = Math.floor(a.length / 4);
	for (let c = 0; c < chunks; c++) for (let l = 0; l < 4; l++) s[l] += a[4 * c + l] * b[4 * c + l];
	let total = (s[0] + s[1]) + (s[2] + s[3]);
	for (let i = 4 * chunks; i < a.length; i++) total += a[i] * b[i];
	return total;
}

/** linear.rs `Pcr::solve`: A x = b from x = 0, preconditioned conjugate residuals; returns { iterations, residual }. */
export function pcrSolve(n, b, x, { relative, absolute, cap }, precondition, apply) {
	const r = Float64Array.from(b.subarray ? b.subarray(0, n) : b.slice(0, n));
	const z = new Float64Array(n), p = new Float64Array(n), ap = new Float64Array(n), az = new Float64Array(n), mz = new Float64Array(n);
	x.fill(0, 0, n);
	precondition(r, z);
	const norm = v => { let s = 0; for (let i = 0; i < v.length; i++) s += v[i] * v[i]; return Math.sqrt(s); };
	const start = norm(z);
	const goal = rmax(relative * start, absolute);
	if (start === 0 || !Number.isFinite(start)) return { iterations: 0, residual: start };
	apply(z, az);
	p.set(z);
	ap.set(az);
	let rz = pcrDot(z, az);
	let residual = start;
	let iterations = 0;
	while (iterations < cap) {
		iterations++;
		precondition(ap, mz);
		const denominator = pcrDot(ap, mz);
		if (denominator <= 0 || !Number.isFinite(denominator)) break;
		const alpha = rz / denominator;
		for (let i = 0; i < n; i++) {
			x[i] += alpha * p[i];
			r[i] -= alpha * ap[i];
			z[i] -= alpha * mz[i];
		}
		residual = norm(z);
		if (residual <= goal) break;
		apply(z, az);
		const next = pcrDot(z, az);
		if (rz === 0 || Number.isNaN(rz)) break;
		const beta = next / rz;
		rz = next;
		for (let i = 0; i < n; i++) {
			p[i] = z[i] + beta * p[i];
			ap[i] = az[i] + beta * ap[i];
		}
	}
	return { iterations, residual };
}

// ---------------------------------------------------------------------------------------------------------------------
// point.rs

/** point.rs `AngularPoint::new`. */
export function angularPoint(lever, spin, dt) {
	const halfTurn = scale3(spin, 0.5 * dt);
	const linear = cross3(spin, lever);
	return { lever, halfTurn, quadratic: cross3(halfTurn, linear) };
}

/** point.rs `AngularPoint::angular_impulse`. */
export function angularImpulse(point, impulse) {
	const { lever, halfTurn } = point;
	return sub3(add3(add3(cross3(lever, impulse), scale3(lever, dot3(halfTurn, impulse))), scale3(impulse, dot3(halfTurn, lever))),
		scale3(halfTurn, 2 * dot3(lever, impulse)));
}

const outer3 = (a, b) => [0, 1, 2].map(i => [a[i] * b[0], a[i] * b[1], a[i] * b[2]]);

/** point.rs `positive_curvature`: rows of the 3x3 matrix (M[row][col]). */
export function positiveCurvature(lever, impulse) {
	const length = Math.sqrt(dot3(lever, lever));
	const magnitude = Math.sqrt(dot3(impulse, impulse));
	if (length === 0 || magnitude === 0) return [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
	const r = [lever[0] / length, lever[1] / length, lever[2] / length];
	const p = [impulse[0] / magnitude, impulse[1] / magnitude, impulse[2] / magnitude];
	const cosine = clamp(dot3(r, p), -1, 1);
	const scale = length * magnitude;
	if (cosine < 0) {
		const difference = sub3(r, p);
		const f = 0.25 * scale * (1 + cosine) / (1 - cosine);
		return outer3(difference, difference).map(row => row.map(x => x * f));
	}
	const sum = add3(r, p);
	const rp = outer3(r, p), pr = outer3(p, r), ss = outer3(sum, sum);
	const f = 0.25 * (1 - cosine) / (1 + cosine);
	return [0, 1, 2].map(i => [0, 1, 2].map(j => (((i === j ? 1 : 0) * cosine - (rp[i][j] + pr[i][j]) * 0.5) + ss[i][j] * f) * scale));
}

/** point.rs `Pivot::linearize`: the pivot's three rows' angular Jacobians and targets at the iterate `v`. */
export function linearizePivot(pivot, rows, v, dt) {
	const block = rows.slice(pivot.at, pivot.at + 3);
	let target = [...pivot.target];
	for (let side = 0; side < 2; side++) {
		const local = block[0].local[side];
		if (local === FIXED || isZero3(pivot.levers[side])) continue;
		const w = v[local];
		const point = angularPoint(pivot.levers[side], [w[3], w[4], w[5]], dt);
		const sign = side === 0 ? -1 : 1;
		target = add3(target, scale3(point.quadratic, sign));
		block.forEach((eq, axis) => {
			const a = scale3(angularImpulse(point, AXES[axis]), sign);
			eq.j[side][3] = a[0]; eq.j[side][4] = a[1]; eq.j[side][5] = a[2];
		});
	}
	block.forEach((eq, axis) => { eq.target = target[axis]; });
}

/** point.rs `Pivot::add_stiffness`: add(body, r, c, value) for each loaded pivot's angular curvature. */
export function pivotStiffness(pivots, rows, dt, add) {
	for (const pivot of pivots) {
		const block = rows.slice(pivot.at, pivot.at + 3);
		const impulse = [block[0].p, block[1].p, block[2].p];
		if (isZero3(impulse)) continue;
		block[0].local.forEach((body, side) => {
			if (body === FIXED || isZero3(pivot.levers[side])) return;
			const signed = side === 0 ? scale3(impulse, -1) : impulse;
			const m = positiveCurvature(pivot.levers[side], signed);
			for (let col = 0; col < 3; col++) for (let row = 0; row < 3; row++) add(body, 3 + row, 3 + col, m[row][col] * dt);
		});
	}
}

function pivotWork(pivot, rows, delta, dt) {
	const block = rows.slice(pivot.at, pivot.at + 3);
	let slope = [0, 0, 0];
	let remainder = [0, 0, 0];
	block[0].local.forEach((body, side) => {
		if (body === FIXED) return;
		const at = 6 * body;
		const linear = [delta[at], delta[at + 1], delta[at + 2]];
		const spin = [delta[at + 3], delta[at + 4], delta[at + 5]];
		const sign = side === 0 ? -1 : 1;
		slope = add3(slope, scale3(linear, sign));
		for (let axis = 0; axis < 3; axis++) slope[axis] += dot3(spin, block[axis].j[side].slice(3, 6));
		remainder = add3(remainder, scale3(cross3(spin, cross3(spin, pivot.levers[side])), sign));
	});
	remainder = scale3(remainder, 0.5 * dt);
	const work = [0, 0, 0];
	block.forEach((eq, axis) => {
		const q = remainder[axis];
		work[1] += eq.k * slope[axis] * q;
		work[2] += 0.5 * eq.k * q * q;
	});
	return work;
}

/** point.rs `Pivot::limit_step`: cuts `delta` in place; returns whether it cut. */
export function limitStep(pivots, rows, rhs, delta, dt) {
	if (!pivots.length) return false;
	const work = [0, 0, 0];
	for (const pivot of pivots) pivotWork(pivot, rows, delta, dt).forEach((w, i) => { work[i] += w; });
	if (work[0] === 0 && work[1] === 0 && work[2] === 0) return false;
	let descent = 0;
	for (let i = 0; i < rhs.length; i++) descent += rhs[i] * delta[i];
	const fraction = stepFraction(descent, work);
	if (fraction === 0) delta.fill(0);
	else if (fraction < 1) for (let i = 0; i < delta.length; i++) delta[i] *= fraction;
	return fraction < 1;
}

// ---------------------------------------------------------------------------------------------------------------------
// distance.rs

function radialMotion(axis, inverseRadius, velocity, dt) {
	const radial = dot3(axis, velocity);
	const transverse = sub3(velocity, scale3(axis, radial));
	const scale = dt * inverseRadius;
	return [add3(axis, scale3(transverse, scale)), radial + 0.5 * scale * dot3(transverse, transverse)];
}

/** distance.rs `ActiveDistance::update`: the row's Jacobian and target at the current iterate. */
export function updateDistance(d, rows, v, dt) {
	const eq = rows[d.at];
	let relative = [0, 0, 0];
	let rotational = [0, 0, 0];
	const points = [0, 1].map(side => {
		let velocity, spin;
		if (eq.local[side] === FIXED) [velocity, spin] = d.geometry.motion[side];
		else {
			const w = v[eq.local[side]];
			velocity = [w[0], w[1], w[2]];
			spin = [w[3], w[4], w[5]];
		}
		const arm = d.geometry.arms[side];
		const point = angularPoint(arm, spin, dt);
		const motion = add3(velocity, cross3(spin, arm));
		const sign = side === 0 ? -1 : 1;
		relative = add3(relative, scale3(motion, sign));
		rotational = add3(rotational, scale3(point.quadratic, sign));
		return point;
	});
	const [gradient, radial] = radialMotion(d.axis, d.inverseRadius, relative, dt);
	points.forEach((point, side) => {
		if (eq.local[side] === FIXED) return;
		const sign = side === 0 ? -d.sign : d.sign;
		const arm = d.geometry.arms[side];
		const angular = add3(angularImpulse(point, d.axis), cross3(arm, sub3(gradient, d.axis)));
		const g = scale3(gradient, sign), a = scale3(angular, sign);
		eq.j[side] = [g[0], g[1], g[2], a[0], a[1], a[2]];
	});
	const speed = radial + dot3(d.axis, rotational);
	eq.target = jv(eq, v) - d.sign * speed + d.geometry.target;
}

function outer6(block, weight, a, b) {
	for (let r = 0; r < 6; r++) {
		const x = weight * a[r];
		if (x === 0) continue;
		for (let c = 0; c < 6; c++) block[6 * r + c] += x * b[c];
	}
}

/** distance.rs `tension_sums`: [a][b] 6x6 blocks of Σ weight·J[a]ᵀJ[b]. */
function tensionSums(transverse, weight) {
	const sums = [[new Float64Array(36), new Float64Array(36)], [new Float64Array(36), new Float64Array(36)]];
	for (const j of transverse) for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) outer6(sums[a][b], weight, j[a], j[b]);
	return sums;
}

/** distance.rs `add_tension`: add(index, row, { weight } | { sums }). */
function distanceTension(d, rows, projector, add) {
	const row = { ...rows[d.at] };
	const tension = -d.sign * row.p;
	if (tension <= 0) return;
	const weight = d.curvature * tension;
	const transverse = d.transverse.slice(0, d.rows);
	if (projector) { add(d.at, row, { sums: tensionSums(transverse, weight) }); return; }
	for (const j of transverse) add(d.at, { ...row, j }, { weight });
}

function distanceRemainder(d, eq, delta, dt) {
	let relative = [0, 0, 0], rotation = [0, 0, 0], slope = 0;
	eq.local.forEach((body, end) => {
		if (body === FIXED) return;
		const at = 6 * body;
		const linear = [delta[at], delta[at + 1], delta[at + 2]];
		const spin = [delta[at + 3], delta[at + 4], delta[at + 5]];
		const arm = d.geometry.arms[end];
		const sign = end === 0 ? -1 : 1;
		relative = add3(relative, scale3(add3(linear, cross3(spin, arm)), sign));
		rotation = add3(rotation, scale3(cross3(spin, cross3(spin, arm)), sign));
		let s = 0;
		for (let c = 0; c < 6; c++) s += eq.j[end][c] * delta[at + c];
		slope += s;
	});
	const tangent = sub3(relative, scale3(d.axis, dot3(d.axis, relative)));
	const angular = d.sign * (0.5 * dt) * dot3(d.axis, rotation);
	const remainder = d.sign * 0.5 * d.curvature * dot3(tangent, tangent) + angular;
	return [rmax(-eq.p * angular, 0), eq.k * Math.abs(slope * remainder), 0.5 * eq.k * remainder * remainder];
}

/** distance.rs `step_fraction`: the fraction of the Newton step the distance rows allow. */
export function distanceStepFraction(distances, rows, rhs, delta, dt) {
	if (!distances.length) return 1;
	const error = [0, 0, 0];
	for (const d of distances) distanceRemainder(d, rows[d.at], delta, dt).forEach((t, i) => { error[i] += t; });
	if (error[0] === 0 && error[1] === 0 && error[2] === 0) return 1;
	let descent = 0;
	for (let i = 0; i < rhs.length; i++) descent += rhs[i] * delta[i];
	if (!Number.isFinite(descent) || descent <= 0 || error.some(e => !Number.isFinite(e))) return 0;
	const [quadratic, cubic, quartic] = error;
	let fraction = 1;
	while (fraction * (quadratic + fraction * (cubic + fraction * quartic)) > (1 - 0.5 * fraction) * descent) fraction *= 0.5;
	return fraction;
}

// ---------------------------------------------------------------------------------------------------------------------
// mod.rs: the island Hessian as 6x6 blocks (`Blocks`).

class Blocks {
	constructor() { this.diag = []; this.off = []; this.baseDiag = []; this.baseOff = []; this.pairs = []; this.eqBlock = []; }

	structure(rows) {
		const keys = [];
		this.eqBlock = rows.map(() => FIXED);
		rows.forEach((eq, e) => {
			const [a, b] = eq.local;
			if (a !== FIXED && b !== FIXED && a !== b) keys.push([Math.min(a, b), Math.max(a, b), e]);
		});
		keys.sort((x, y) => x[0] - y[0] || x[1] - y[1] || x[2] - y[2]);
		this.pairs = [];
		let last = null;
		for (const [lo, hi, e] of keys) {
			if (!last || last[0] !== lo || last[1] !== hi) { this.pairs.push([lo, hi]); last = [lo, hi]; }
			this.eqBlock[e] = this.pairs.length - 1;
		}
		this.off = this.pairs.map(() => new Float64Array(36));
	}

	add(block, x, y, weight) {
		for (let side = 0; side < 2; side++) if (x.local[side] !== FIXED) outer6(this.diag[x.local[side]], weight, x.j[side], y.j[side]);
		if (block !== FIXED) {
			const [lo, hi] = x.local[0] < x.local[1] ? [0, 1] : [1, 0];
			outer6(this.off[block], weight, x.j[lo], y.j[hi]);
		}
	}

	addSums(block, x, sums) {
		const add = (cells, sum) => { for (let i = 0; i < 36; i++) cells[i] += sum[i]; };
		x.local.forEach((l, side) => { if (l !== FIXED) add(this.diag[l], sums[side][side]); });
		if (block !== FIXED) {
			const [lo, hi] = x.local[0] < x.local[1] ? [0, 1] : [1, 0];
			add(this.off[block], sums[lo][hi]);
		}
	}

	static nominal(rows, e) {
		const eq = rows[e];
		if (eq.curved || eq.distance) return [0, 0, 0];
		switch (eq.kind) {
			case "Tangent": return [eq.k, 0, rows[e + 1].k];
			case "Normal": case "Bounded": case "Force": return [eq.k, 0, 0];
			default: return [0, 0, 0];
		}
	}

	prepare(state, rows, n) {
		this.assembleWith(state, rows, n, Blocks.nominal);
		this.baseDiag = this.diag;
		this.baseOff = this.off;
		this.diag = [];
		this.off = this.pairs.map(() => new Float64Array(36));
	}

	assemble(rows) {
		this.diag = this.baseDiag.map(b => Float64Array.from(b));
		this.off = this.baseOff.map(b => Float64Array.from(b));
		let e = 0;
		while (e < rows.length) {
			const eq = rows[e];
			const nominal = Blocks.nominal(rows, e);
			const h = [eq.h[0] - nominal[0], eq.h[1] - nominal[1], eq.h[2] - nominal[2]];
			if (eq.kind === "Tangent") {
				if (h[0] !== 0 || h[1] !== 0 || h[2] !== 0) {
					const [a, b] = [rows[e], rows[e + 1]];
					const block = this.eqBlock[e];
					if (h[0] !== 0) this.add(block, a, a, h[0]);
					if (h[1] !== 0) { this.add(block, a, b, h[1]); this.add(block, b, a, h[1]); }
					if (h[2] !== 0) this.add(block, b, b, h[2]);
				}
				e += 2;
				continue;
			}
			if (h[0] !== 0) this.add(this.eqBlock[e], eq, eq, h[0]);
			e++;
		}
	}

	assembleWith(state, rows, n, weight) {
		this.diag = [];
		for (let l = 0; l < n; l++) {
			const block = new Float64Array(36);
			for (let c = 0; c < 3; c++) block[7 * c] = state.bodies[l].m;
			const i = state.bodies[l].inertia;
			for (let r = 0; r < 3; r++) for (let c = 0; c < 3; c++) block[6 * (3 + r) + 3 + c] = i[c * 3 + r];
			this.diag.push(block);
		}
		this.off = this.pairs.map(() => new Float64Array(36));
		let e = 0;
		while (e < rows.length) {
			const eq = rows[e];
			if (eq.kind === "Tangent") {
				const h = weight(rows, e);
				if (h[0] !== 0 || h[1] !== 0 || h[2] !== 0) {
					const [a, b] = [rows[e], rows[e + 1]];
					const block = this.eqBlock[e];
					this.add(block, a, a, h[0]);
					if (h[1] !== 0) { this.add(block, a, b, h[1]); this.add(block, b, a, h[1]); }
					this.add(block, b, b, h[2]);
				}
				e += 2;
				continue;
			}
			const h = weight(rows, e);
			if (h[0] !== 0) this.add(this.eqBlock[e], eq, eq, h[0]);
			e++;
		}
	}

	product(n, x, y) {
		for (let l = 0; l < n; l++) {
			const block = this.diag[l];
			for (let r = 0; r < 6; r++) {
				let s = 0;
				for (let c = 0; c < 6; c++) s += block[6 * r + c] * x[6 * l + c];
				y[6 * l + r] = s;
			}
		}
		this.pairs.forEach(([lo, hi], k) => {
			const block = this.off[k];
			const [a, b] = [6 * lo, 6 * hi];
			for (let r = 0; r < 6; r++) {
				let s = 0;
				for (let c = 0; c < 6; c++) s += block[6 * r + c] * x[b + c];
				y[a + r] += s;
			}
			for (let c = 0; c < 6; c++) {
				let s = 0;
				for (let r = 0; r < 6; r++) s += block[6 * r + c] * x[a + r];
				y[b + c] += s;
			}
		});
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// mod.rs: one dual iteration's pieces.

function projectMagnitude(state, group) {
	const trial = [0, 0, 0];
	group.forEach((eq, i) => {
		const c = jv(eq, state.v) - eq.target + eq.alpha * eq.mu;
		trial[i] = eq.mu - eq.k * c;
	});
	let sq = 0;
	for (const p of trial) sq += p * p;
	const norm = Math.sqrt(sq);
	const bound = group[0].hi;
	const scale = norm > bound ? bound / norm : 1;
	return [trial.map(p => p * scale), scale];
}

/** r-engine's soft-row law (Kind::Force): the impulse at Jv and its Hessian weight, and the multiplier the dual update keeps. */
export function forceLaw(eq, jvValue, forceFlat = true) {
	const free = -(eq.alpha + eq.k * (jvValue - eq.target));
	let p, h;
	if (Math.abs(free) <= eq.hi) { p = free; h = eq.k; }
	else if (!forceFlat) { p = signum(free) * eq.hi; h = eq.k * eq.hi / Math.abs(free); }
	else { p = signum(free) * eq.hi; h = 0; }
	return { p, h, mu: clamp(free, eq.lo, eq.hi) };
}

function rowForce(state, eq, index, ctx, hooks) {
	const value = jv(eq, state.v);
	if (hooks.force) {
		const o = hooks.force(eq, { ...ctx, index, jv: value });
		return { p: o.p, h: o.h ?? 0, mu: o.mu ?? o.p };
	}
	return forceLaw(eq, value, state.switches.forceFlat);
}

/** NextGen::evaluate: each row's impulse p and Hessian weight h at the current iterate. */
function evaluate(state, ctx, hooks) {
	const rows = state.rows;
	let e = 0;
	while (e < rows.length) {
		const width = rows[e].axes || 1;
		if (width > 1) {
			const group = rows.slice(e, e + width);
			const [impulse, scale] = projectMagnitude(state, group);
			group.forEach((eq, i) => { eq.p = impulse[i]; eq.h = [eq.k * scale, 0, 0]; });
			e += width;
			continue;
		}
		const eq = rows[e];
		if (hooks.evaluate && eq.kind !== "Tangent" && eq.kind !== "TangentSecond") {
			const o = hooks.evaluate(eq, { ...ctx, index: e, jv: jv(eq, state.v) });
			if (o) { eq.p = o.p; eq.h = Array.isArray(o.h) ? o.h : [o.h ?? 0, 0, 0]; e++; continue; }
		}
		switch (eq.kind) {
			case "Normal": case "Bounded": {
				if (eq.left) { eq.p = 0; eq.h = [0, 0, 0]; e++; continue; }
				const c = jv(eq, state.v) - eq.target + eq.alpha * eq.mu;
				const y = eq.mu - eq.k * c;
				if (eq.kind === "Normal" && (eq.hi === Infinity || y <= eq.hi)) { eq.p = rmax(y, 0); eq.h = [eq.k, 0, 0]; }
				else if (y > eq.lo && y < eq.hi) { eq.p = y; eq.h = [eq.k, 0, 0]; }
				else {
					const bound = clamp(y, eq.lo, eq.hi);
					eq.p = bound;
					const weight = bound !== 0 && signum(bound) === signum(y) ? eq.k * Math.abs(bound) / Math.abs(y) : 0;
					eq.h = [weight, 0, 0];
				}
				e++;
				break;
			}
			case "Tangent": {
				const normal = e > 0 && rows[e - 1].kind === "Normal" ? rows[e - 1] : null;
				const bound = normal ? normal.friction * normal.p : 0;
				const [a, b] = [rows[e], rows[e + 1]];
				const c1 = jv(a, state.v) - a.target + a.alpha * a.mu;
				const c2 = jv(b, state.v) - b.target + b.alpha * b.mu;
				const k = [a.k, b.k];
				const y = [a.mu - k[0] * c1, b.mu - k[1] * c2];
				const size = Math.hypot(y[0], y[1]);
				if (a.joint && bound <= 0) { a.p = 0; b.p = 0; a.h = [0, 0, 0]; }
				else if (size <= bound) { a.p = y[0]; b.p = y[1]; a.h = [k[0], 0, k[1]]; }
				else if (bound <= 0) { a.p = 0; b.p = 0; a.h = [0, 0, 0]; }
				else {
					const s = bound / size;
					a.p = y[0] * s; b.p = y[1] * s;
					a.h = [k[0] * s, 0, k[1] * s];
				}
				b.h = [0, 0, 0];
				e += 2;
				break;
			}
			case "Force": {
				const f = rowForce(state, eq, e, ctx, hooks);
				eq.p = f.p;
				eq.h = [f.h, 0, 0];
				e++;
				break;
			}
			case "Prescribed": eq.p = eq.lo; eq.h = [0, 0, 0]; e++; break;
			default: e++;
		}
	}
}

function addOuter(dense, dof, a, b, weight) {
	for (let sa = 0; sa < 2; sa++) {
		if (a.local[sa] === FIXED) continue;
		const la = a.local[sa];
		for (let sb = 0; sb < 2; sb++) {
			if (b.local[sb] === FIXED) continue;
			const lb = b.local[sb];
			for (let r = 0; r < 6; r++) {
				const x = a.j[sa][r] * weight;
				if (x === 0) continue;
				const at = (6 * la + r) * dof + 6 * lb;
				for (let c = 0; c < 6; c++) dense[at + c] += x * b.j[sb][c];
			}
		}
	}
}

function addSumsDense(dense, dof, row, sums) {
	row.local.forEach((la, sa) => {
		if (la === FIXED) return;
		row.local.forEach((lb, sb) => {
			if (lb === FIXED) return;
			for (let r = 0; r < 6; r++) {
				const at = (6 * la + r) * dof + 6 * lb;
				for (let c = 0; c < 6; c++) dense[at + c] += sums[sa][sb][6 * r + c];
			}
		});
	});
}

/** NextGen::newton: one Newton step at the current iterate. Leaves rhs (−gradient) and delta; returns the linear stats. */
function newton(state, blocks, n, cap, dt, ctx, hooks, work) {
	const { rows, bodies, v } = state;
	evaluate(state, ctx, hooks);
	const dof = 6 * n;
	const grad = new Float64Array(dof);
	for (let l = 0; l < n; l++) {
		const [vl, vt, b] = [v[l], bodies[l].vt, bodies[l]];
		for (let c = 0; c < 3; c++) grad[6 * l + c] = b.m * (vl[c] - vt[c]);
		const iw = mul3(b.inertia, [vl[3] - vt[3], vl[4] - vt[4], vl[5] - vt[5]]);
		for (let c = 0; c < 3; c++) grad[6 * l + 3 + c] = iw[c];
	}
	for (const eq of rows) {
		if (eq.p === 0) continue;
		for (let side = 0; side < 2; side++) {
			if (eq.local[side] === FIXED) continue;
			const l = eq.local[side];
			for (let c = 0; c < 6; c++) grad[6 * l + c] -= eq.j[side][c] * eq.p;
		}
	}
	let gradient = 0;
	for (let l = 0; l < n; l++) {
		for (let c = 0; c < 3; c++) { const x = grad[6 * l + c] * bodies[l].invM; gradient += x * x; }
		const a = mul3(bodies[l].invInertia, [grad[6 * l + 3], grad[6 * l + 4], grad[6 * l + 5]]);
		gradient += a[0] * a[0] + a[1] * a[1] + a[2] * a[2];
	}
	gradient = Math.sqrt(gradient);
	const rhs = grad;
	for (let i = 0; i < dof; i++) rhs[i] = -rhs[i];
	const delta = new Float64Array(dof);
	work.rhs = rhs;
	work.delta = delta;
	const projector = state.switches.distanceProjector;
	if (n <= 2 || hooks.dense) {
		const dense = new Float64Array(dof * dof);
		for (let l = 0; l < n; l++) {
			for (let c = 0; c < 3; c++) dense[(6 * l + c) * dof + 6 * l + c] = bodies[l].m;
			const i = bodies[l].inertia;
			for (let r = 0; r < 3; r++) for (let c = 0; c < 3; c++) dense[(6 * l + 3 + r) * dof + 6 * l + 3 + c] = i[c * 3 + r];
		}
		let e = 0;
		while (e < rows.length) {
			const eq = rows[e];
			if (eq.kind === "Tangent") {
				const pair = [rows[e], rows[e + 1]];
				const h = eq.h;
				const weight = [[h[0], h[1]], [h[1], h[2]]];
				for (let a = 0; a < 2; a++) for (let b = 0; b < 2; b++) if (weight[a][b] !== 0) addOuter(dense, dof, pair[a], pair[b], weight[a][b]);
				e += 2;
				continue;
			}
			if (eq.h[0] !== 0) addOuter(dense, dof, eq, eq, eq.h[0]);
			e++;
		}
		pivotStiffness(state.pivots, rows, dt, (body, r, c, value) => { dense[(6 * body + r) * dof + 6 * body + c] += value; });
		for (const d of state.distances) {
			distanceTension(d, rows, projector, (_, row, t) => (t.sums ? addSumsDense(dense, dof, row, t.sums) : addOuter(dense, dof, row, row, t.weight)));
		}
		delta.set(rhs);
		if (!cholesky(dense, delta, dof)) delta.fill(0);
		return { iterations: 0, residual: 0, gradient };
	}
	blocks.assemble(rows);
	pivotStiffness(state.pivots, rows, dt, (body, r, c, value) => { blocks.diag[body][6 * r + c] += value; });
	for (const d of state.distances) {
		distanceTension(d, rows, projector, (index, row, t) => (t.sums ? blocks.addSums(blocks.eqBlock[index], row, t.sums)
			: blocks.add(blocks.eqBlock[index], row, row, t.weight)));
	}
	if (!blocks.pairs.length) {
		for (let l = 0; l < n; l++) {
			const dense = Float64Array.from(blocks.diag[l]);
			const x = rhs.slice(6 * l, 6 * l + 6);
			if (!cholesky(dense, x, 6)) x.fill(0);
			delta.set(x, 6 * l);
		}
		return { iterations: 0, residual: 0, gradient };
	}
	const inverse = new Float64Array(36 * n);
	for (let l = 0; l < n; l++) {
		const block = blocks.diag[l];
		let inv = invert6(block);
		if (!inv) {
			inv = new Float64Array(36);
			for (let c = 0; c < 6; c++) { const d = block[c * 7]; inv[c * 7] = d > 0 ? 1 / d : 0; }
		}
		inverse.set(inv, 36 * l);
	}
	const precondition = (r, z) => {
		for (let l = 0; l < n; l++) {
			const m = 36 * l, o = 6 * l;
			for (let row = 0; row < 6; row++) {
				const k = m + 6 * row;
				z[o + row] = inverse[k] * r[o] + inverse[k + 1] * r[o + 1] + inverse[k + 2] * r[o + 2] + inverse[k + 3] * r[o + 3]
					+ inverse[k + 4] * r[o + 4] + inverse[k + 5] * r[o + 5];
			}
		}
	};
	const stop = { relative: state.switches.linearRelative, absolute: state.switches.linearAbsolute, cap };
	const result = pcrSolve(dof, rhs, delta, stop, precondition, (x, y) => blocks.product(n, x, y));
	return { iterations: result.iterations, residual: result.residual, gradient };
}

/** NextGen::dual_update: the multipliers after a Newton step; a contact normal's is capped at `cap` (PenaltyMax·dt). */
function dualUpdate(state, cap, ctx, hooks) {
	const rows = state.rows;
	let e = 0;
	while (e < rows.length) {
		const width = rows[e].axes || 1;
		if (width > 1) {
			const group = rows.slice(e, e + width);
			const [impulse] = projectMagnitude(state, group);
			group.forEach((eq, i) => { eq.mu = impulse[i]; });
			e += width;
			continue;
		}
		const eq = rows[e];
		if (hooks.dual && eq.kind !== "Tangent" && eq.kind !== "TangentSecond") {
			const mu = hooks.dual(eq, { ...ctx, index: e, jv: jv(eq, state.v) });
			if (mu !== undefined && mu !== null) { eq.mu = mu; e++; continue; }
		}
		switch (eq.kind) {
			case "Normal": {
				const c = jv(eq, state.v) - eq.target + eq.alpha * eq.mu;
				eq.mu = rmin(rmax(eq.mu - eq.k * c, 0), eq.hi);
				if (!eq.joint) eq.mu = rmin(eq.mu, cap);
				e++;
				break;
			}
			case "Bounded": {
				const c = jv(eq, state.v) - eq.target + eq.alpha * eq.mu;
				eq.mu = clamp(eq.mu - eq.k * c, eq.lo, eq.hi);
				e++;
				break;
			}
			case "Tangent": {
				const bound = e > 0 && rows[e - 1].kind === "Normal" ? rows[e - 1].friction * rmax(rows[e - 1].mu, 0) : 0;
				const [a, b] = [rows[e], rows[e + 1]];
				const c1 = jv(a, state.v) - a.target + a.alpha * a.mu;
				const c2 = jv(b, state.v) - b.target + b.alpha * b.mu;
				const y = [a.mu - a.k * c1, b.mu - b.k * c2];
				const size = Math.hypot(y[0], y[1]);
				const s = size > bound && size > 0 ? bound / size : 1;
				a.mu = y[0] * s;
				b.mu = y[1] * s;
				e += 2;
				break;
			}
			case "Force": eq.mu = rowForce(state, eq, e, ctx, hooks).mu; e++; break;
			case "Prescribed": eq.mu = eq.lo; e++; break;
			default: e++;
		}
	}
}

/** NextGen::objective: Studio's logged terms ½Σ m|v − ṽ|² and Σ k·c·(c/2 − μ/ρ). */
export function objective(state, v) {
	let inertial = 0;
	state.bodies.forEach((b, l) => {
		const d = v[l].map((x, c) => x - b.vt[c]);
		inertial += 0.5 * b.m * (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]);
		const iw = mul3(b.inertia, [d[3], d[4], d[5]]);
		inertial += 0.5 * (iw[0] * d[3] + iw[1] * d[4] + iw[2] * d[5]);
	});
	let al = 0;
	for (const eq of state.rows) {
		if (eq.kind === "Force" || eq.kind === "Prescribed" || eq.logged === "RodCone") continue;
		const c = jv(eq, v) - eq.target;
		if (eq.kind === "Normal" && c - eq.mu / eq.rho >= 0 && eq.mu === 0) continue;
		if ((eq.kind === "Tangent" || eq.kind === "TangentSecond") && eq.mu === 0 && c === 0) continue;
		al += eq.k * c * (0.5 * c - eq.mu / eq.rho);
	}
	return [inertial, al];
}

/** NextGen::kkt: stationarity and feasibility at the start of an iteration. */
export function kkt(state, dt, ctx = {}, hooks = {}) {
	const n = state.bodies.length;
	const force = Array.from({ length: n }, () => [0, 0, 0, 0, 0, 0]);
	let feasibility = 0;
	state.rows.forEach((eq, index) => {
		const mu = eq.kind === "Force" ? rowForce(state, eq, index, ctx, hooks).mu : eq.kind === "Prescribed" ? eq.lo : eq.mu;
		for (let side = 0; side < 2; side++) {
			if (eq.local[side] === FIXED) continue;
			const f = force[eq.local[side]];
			for (let c = 0; c < 6; c++) f[c] += eq.j[side][c] * mu;
		}
		if (eq.kind === "Force" || eq.kind === "Prescribed") return;
		const c = jv(eq, state.v) - eq.target + eq.alpha * eq.mu;
		if (eq.kind === "Normal" && c > 0) return;
		if (eq.kind === "Bounded" && ((eq.mu <= eq.lo && c > 0) || (eq.mu >= eq.hi && c < 0))) return;
		feasibility = rmax(feasibility, Math.abs(c) * dt);
	});
	let stationarity = 0;
	force.forEach((f, l) => {
		const b = state.bodies[l];
		const a = mul3(b.invInertia, [f[3], f[4], f[5]]);
		const response = [f[0] * b.invM, f[1] * b.invM, f[2] * b.invM, a[0], a[1], a[2]];
		for (let c = 0; c < 6; c++) stationarity = rmax(stationarity, Math.abs(state.v[l][c] - b.vt[c] - response[c]));
	});
	return [stationarity, feasibility];
}

// ---------------------------------------------------------------------------------------------------------------------
// The step.

/** A trace line's `replay` as solver state: bodies, rows (local null → FIXED), pivots, distances, switches. */
export function parseReplay(step) {
	const r = step.replay;
	const list = a => a.map(num);
	const bodies = r.bodies.map(b => ({ m: num(b.m), invM: num(b.invM), inertia: list(b.inertia), invInertia: list(b.invInertia),
		v: list(b.v), v0: list(b.v0), vt: list(b.vt) }));
	const rows = r.rows.map(q => ({
		kind: q.kind, local: q.local.map(l => (l === null ? FIXED : l)), body: q.body?.map(l => (l === null ? FIXED : l)), j: q.j.map(list),
		target: num(q.target), lo: num(q.lo), hi: num(q.hi), alpha: num(q.alpha), rho: num(q.rho), k: num(q.k), mu: num(q.mu),
		friction: num(q.friction), joint: q.joint, exits: q.exits, left: q.left, axes: q.axes, curved: q.curved, mass: num(q.mass),
		force: num(q.force), lagged: num(q.lagged), boundary: num(q.boundary), sign: num(q.sign), active: q.active, angular: q.angular,
		rigid: q.rigid, scale: num(q.scale), p: num(q.p), h: list(q.h), owner: q.owner, block: q.block, distance: q.distance, logged: q.logged,
	}));
	const pivots = (r.pivots ?? []).map(p => ({ at: p.at, levers: p.levers.map(list), target: list(p.target) }));
	const distances = (r.distances ?? []).map(d => ({
		at: d.at, axis: list(d.axis), inverseRadius: num(d.inverseRadius), sign: num(d.sign), transverse: d.transverse.map(t => t.map(list)),
		rows: d.rows, curvature: num(d.curvature), startJ: d.startJ.map(list), startTarget: num(d.startTarget),
		geometry: { gap: list(d.geometry.gap), arms: d.geometry.arms.map(list), motion: d.geometry.motion.map(m => m.map(list)),
			target: num(d.geometry.target) },
	}));
	return { bodies, rows, pivots, distances, switches: { ...DEFAULT_SWITCHES, ...r.switches }, v: bodies.map(b => [...b.v]) };
}

/** The linear solver Studio's trace names for this island (trace::Solver). */
export function solverName(rows, n) {
	const coupled = rows.some(eq => eq.local[0] !== FIXED && eq.local[1] !== FIXED && eq.local[0] !== eq.local[1]);
	return !coupled ? "Direct_BlockDiagonal" : n === 2 ? "Direct_TwoBody" : n === 3 ? "Iterative_PCR" : "Iterative_PCR_SIMD";
}

/**
 * Replays one trace step's velocity stage. Returns { covered: false, reason } for a step it does not repeat, else
 * { covered: true, state, solver, its: [{ al, residual[], mu[], kkt, obj, error, newton, cut, fraction }], v, maxSpeed }.
 */
export function replayStep(step, overrides = {}) {
	if (!step?.replay) throw new Error("the step has no replay input (trace it with R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS)");
	if (step.replay.float32) return { covered: false, reason: "float32 block-diagonal solve (float32.rs), not repeated" };
	const state = parseReplay(step);
	Object.assign(state.switches, overrides.switches ?? {});
	const dt = num(overrides.dt ?? step.dt);
	const budgets = step.stages?.velocity?.budgets ?? {};
	const stride = Math.round(240 * dt);
	const iterations = overrides.iterations ?? budgets.al ?? 7 * stride;
	const cap = overrides.cap ?? budgets.linear ?? 30 * stride;
	state.dt = dt;
	overrides.setup?.(state);
	const n = state.bodies.length;
	const blocks = n > 2 && !overrides.dense ? new Blocks() : null;
	const prepare = () => { if (blocks) { blocks.structure(state.rows); blocks.prepare(state, state.rows, n); } };
	prepare();
	const { rows, v } = state;
	for (const d of state.distances) updateDistance(d, rows, v, dt);
	const exits = rows.some(eq => eq.exits);
	const its = [];
	const work = {};
	for (let iteration = 0; iteration < iterations; iteration++) {
		const ctx = { state, iteration };
		if (exits && iteration === state.switches.slackExitIterate) {
			for (const eq of rows) if (eq.exits) eq.left = eq.mu - eq.k * (jv(eq, v) - eq.target + eq.alpha * eq.mu) <= 0;
		}
		if (overrides.iterate) { overrides.iterate(state, iteration); prepare(); }
		const before = objective(state, v);
		const stats = kkt(state, dt, { ...ctx, stage: "kkt" }, overrides);
		const linear = newton(state, blocks, n, cap, dt, { ...ctx, stage: "newton" }, overrides, work);
		const { rhs, delta } = work;
		const cut = limitStep(state.pivots, rows, rhs, delta, dt);
		const fraction = distanceStepFraction(state.distances, rows, rhs, delta, dt);
		if (fraction === 0) delta.fill(0);
		else if (fraction !== 1) for (let i = 0; i < delta.length; i++) delta[i] *= fraction;
		for (let l = 0; l < n; l++) for (let c = 0; c < 6; c++) v[l][c] += delta[6 * l + c];
		for (const pivot of state.pivots) linearizePivot(pivot, rows, v, dt);
		for (const d of state.distances) updateDistance(d, rows, v, dt);
		const after = objective(state, v);
		if (!cut || state.switches.dualAfterCut) dualUpdate(state, state.switches.penaltyMax * dt, { ...ctx, stage: "dual" }, overrides);
		let error = 0;
		for (const eq of rows) if (eq.kind !== "Tangent" && eq.kind !== "TangentSecond") error = rmax(error, Math.abs(jv(eq, v) - eq.target) * dt);
		its.push({
			al: iteration, kkt: stats, obj: { inertialBefore: before[0], inertialAfter: after[0], alBefore: before[1], alAfter: after[1] }, error,
			newton: linear, cut, fraction,
			residual: rows.map(eq => jv(eq, v) - eq.target + eq.alpha * eq.mu), mu: rows.map(eq => eq.mu),
		});
	}
	let maxSpeed = 0;
	for (const w of v) maxSpeed = rmax(maxSpeed, Math.sqrt(w[0] * w[0] + w[1] * w[1] + w[2] * w[2]));
	return { covered: true, state, solver: solverName(rows, n), its, v: v.map(w => [...w]), maxSpeed };
}

// ---------------------------------------------------------------------------------------------------------------------
// The check against the step's log.

const SCALE_FLOOR = 1e-12;
const finiteOrNull = x => (Number.isFinite(x) ? x : null);

/** Largest |a − b| over two lists and that over the largest |logged|; a non-finite pair that agrees counts 0. */
export function vectorDiff(logged, replayed) {
	let abs = 0, scale = 0;
	const count = Math.max(logged?.length ?? 0, replayed?.length ?? 0);
	for (let i = 0; i < count; i++) {
		const a = num(logged?.[i]), b = replayed?.[i] ?? NaN;
		if (Number.isFinite(a)) scale = Math.max(scale, Math.abs(a));
		let d;
		if (!Number.isFinite(a) || !Number.isFinite(b)) d = (!Number.isFinite(a) && !Number.isFinite(b) && logged?.[i] === null) || Object.is(a, b) ? 0 : Infinity;
		else d = Math.abs(a - b);
		abs = Math.max(abs, d);
	}
	return { abs, rel: abs === 0 ? 0 : abs / Math.max(scale, SCALE_FLOOR) };
}

const scalarDiff = (a, b) => {
	a = num(a);
	if (!Number.isFinite(a) || !Number.isFinite(b)) return Object.is(a, b) || (Number.isNaN(a) && !Number.isFinite(b)) ? 0 : Infinity;
	const d = Math.abs(a - b);
	return d === 0 ? 0 : d / Math.max(Math.abs(a), Math.abs(b), SCALE_FLOOR);
};

/** Each dual iteration's row residuals and multipliers, and the end's max speed, against the step's log. */
export function compareStep(step, result, tol = 1e-9) {
	const logged = step.stages?.velocity?.its ?? [];
	const its = result.its.map((it, k) => {
		const log = logged[k];
		const rows = log?.rows;
		const residual = rows ? vectorDiff(rows.residual, it.residual) : null;
		const mu = rows ? vectorDiff(rows.mu, it.mu) : null;
		const obj = log?.obj ? Math.max(scalarDiff(log.obj.inertial_term_before, it.obj.inertialBefore), scalarDiff(log.obj.inertial_term_after, it.obj.inertialAfter),
			scalarDiff(log.obj.constraint_al_before, it.obj.alBefore), scalarDiff(log.obj.constraint_al_after, it.obj.alAfter)) : null;
		const kktDiff = log?.kkt ? Math.max(scalarDiff(log.kkt[0], it.kkt[0]), scalarDiff(log.kkt[1], it.kkt[1])) : null;
		return { al: it.al, residual, mu, obj, kkt: kktDiff, error: log ? scalarDiff(log.error, it.error) : null,
			pcr: [log?.newton?.iterations ?? null, it.newton.iterations], linearSolver: log?.newton?.linear_solver ?? null };
	});
	const end = { rEngine: step.end ? num(step.end.maxSpeed) : null, replay: result.maxSpeed };
	end.rel = end.rEngine === null ? null : scalarDiff(step.end.maxSpeed, result.maxSpeed);
	// A row-listed step logs each body's velocity-stage result too (end.v, 6 per body): compare every component.
	if (Array.isArray(step.end?.v)) {
		end.v = vectorDiff(step.end.v.flat(), (result.v ?? []).flat());
		end.rel = Math.max(end.rel ?? 0, end.v.rel);
	}
	const problems = [];
	if (logged.length !== result.its.length) problems.push(`${logged.length} logged dual iterations, ${result.its.length} replayed`);
	let worst = 0;
	for (const it of its) {
		if (!it.residual) { problems.push(`dual ${it.al}: no logged rows`); continue; }
		// the objective, KKT and error too: --studio compares Studio against the replay's objective terms
		worst = Math.max(worst, it.residual.rel, it.mu.rel, it.obj ?? 0, it.kkt ?? 0, it.error ?? 0);
	}
	if (end.rel !== null) worst = Math.max(worst, end.rel);
	if (worst > tol) problems.push(`worst relative difference ${fmt(worst)} > ${tol}`);
	return { its, end, worst, pass: problems.length === 0, problems };
}

const fmt = x => (x === null || x === undefined ? "-" : x === 0 ? "0" : !Number.isFinite(x) ? String(x) : x.toExponential(2));

// ---------------------------------------------------------------------------------------------------------------------
// Against Studio: the same solve in Studio's trace, paired and compared as solve-diff.mjs pairs and compares them.

/** A Studio trace's text: a .flog, or a .flog.zst as the truth cache keeps it. */
export function readStudioTrace(file) {
	const raw = fs.readFileSync(file);
	return (file.endsWith(".zst") ? zstdDecompressSync(raw) : raw).toString("utf8");
}

/** Studio's solve paired with an r-engine step on the step's frame (solve-diff's pairFrame over both traces), or null. */
export function studioPair(studioSolves, rEngineSolves, step, tol = 1e-6) {
	const pairs = pairFrame(studioSolves.filter(s => s.frame === step.f), rEngineSolves.filter(r => r.frame === step.f), tol);
	return pairs.find(([s, r]) => s && r && r.solve === step.solve && r.island === step.island)?.[0] ?? null;
}

// The replay repeats the velocity stage only: the position stage's term and the end's correction and displacement are
// left out on both sides.
const velocityOnly = solve => ({ ...solve, position: null, end: solve.end ? { maxSpeed: solve.end.maxSpeed } : null });

/** The replayed solve in solve-diff's shape: the r-engine step's own (parseREngineTrace) with the replay's iterates and end. */
export function replayedSolve(rEngineSolve, result) {
	return velocityOnly({
		...rEngineSolve,
		its: result.its.map((it, k) => ({
			...rEngineSolve.its[k], al: it.al, inertialBefore: it.obj.inertialBefore, inertialAfter: it.obj.inertialAfter, alBefore: it.obj.alBefore,
			alAfter: it.obj.alAfter, linearIterations: Number.isFinite(it.newton?.iterations) ? it.newton.iterations : rEngineSolve.its[k]?.linearIterations,
		})),
		end: { maxSpeed: result.maxSpeed },
	});
}

const TERMS = ["inertialBefore", "alBefore", "inertialAfter", "alAfter"];

/** The replay against Studio's paired solve: each dual iteration's objective terms side by side (Studio, r-engine's log,
 * replay) and solve-diff's verdict on the velocity stage (compareSolve: the first differing stage, null when it agrees). */
export function compareStudio(studio, rEngineSolve, result, tol = 1e-6) {
	const replayed = replayedSolve(rEngineSolve, result);
	const count = Math.max(replayed.its.length, studio.its.length);
	const its = Array.from({ length: count }, (_, k) => ({
		al: k, ...Object.fromEntries(TERMS.map(t => [t, { studio: studio.its[k]?.[t] ?? null, rEngine: rEngineSolve.its[k]?.[t] ?? null, replay: replayed.its[k]?.[t] ?? null }])),
	}));
	const first = compareSolve(velocityOnly(studio), replayed, tol);
	return { studio: `${studio.solve}:${studio.island}`, its, first, pass: first === null,
		end: { studio: studio.end?.maxSpeed ?? null, rEngine: rEngineSolve.end?.maxSpeed ?? null, replay: result.maxSpeed } };
}

// ---------------------------------------------------------------------------------------------------------------------
// CLI

/** The trace's nextgen steps that carry a replay input, filtered by --solve, --frame and --island. */
export function replaySteps(text, { solve = null, frame = null, island = null } = {}) {
	const steps = [];
	for (const line of text.split(/\r?\n/)) {
		if (!line.startsWith("{")) continue;
		const t = JSON.parse(line);
		if (t.solver && t.solver !== "nextgen") continue;
		if (!t.replay) continue;
		if (solve !== null && t.solve !== solve) continue;
		if (frame !== null && t.f !== frame) continue;
		if (island !== null && t.island !== island) continue;
		steps.push(t);
	}
	return steps;
}

export function parseArgs(argv) {
	const opts = { tol: 1e-9, studioTol: 1e-6, solve: null, frame: null, island: null, json: null, quiet: false, studio: null, rule: null }, rest = [];
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (["--solve", "--frame", "--island", "--tol", "--studio-tol"].includes(a)) {
			if (i + 1 >= argv.length) throw new Error(`${a} needs a value`);
			const value = Number(argv[++i]);
			if (!Number.isFinite(value)) throw new Error(`${a} takes a number`);
			opts[a === "--studio-tol" ? "studioTol" : a.slice(2)] = value;
		} else if (a === "--studio" || a === "--rule") {
			if (i + 1 >= argv.length) throw new Error(`${a} needs a file`);
			opts[a.slice(2)] = argv[++i];
		} else if (a === "--json") opts.json = "-";
		else if (a.startsWith("--json=")) opts.json = a.slice("--json=".length);
		else if (a === "--quiet" || a === "-q") opts.quiet = true;
		else if (a === "--help" || a === "-h") opts.help = true;
		else rest.push(a);
	}
	opts.rest = rest;
	return opts;
}

const g = x => (x === null || x === undefined ? "-" : !Number.isFinite(x) ? String(x) : x.toPrecision(7));

function report(step, result, check, quiet, { studio = null, rule = false, studioMissing = false } = {}) {
	const head = `solve ${step.solve} f${step.f} island ${step.island}`;
	if (!result.covered) return `${head}: ${result.reason}`;
	const s = result.state;
	const lines = [`${head}: dt ${step.dt}, ${s.bodies.length} bodies, ${s.rows.length} rows (${s.pivots.length} pivots, ${s.distances.length} distance), ` +
		`${result.solver}, ${result.its.length} dual iterations${rule ? ", with --rule" : ""}`];
	if (!quiet) {
		lines.push("   al   |Δresidual|  rel        |Δmu|       rel        obj rel    kkt rel    pcr r-engine/replay");
		for (const it of check.its) {
			lines.push(`  ${String(it.al).padStart(3)}   ${fmt(it.residual?.abs).padEnd(10)}  ${fmt(it.residual?.rel).padEnd(9)}  ${fmt(it.mu?.abs).padEnd(10)}  ` +
				`${fmt(it.mu?.rel).padEnd(9)}  ${fmt(it.obj).padEnd(9)}  ${fmt(it.kkt).padEnd(9)}  ${it.pcr[0] ?? "-"}/${it.pcr[1]}`);
		}
	}
	lines.push(`  end maxSpeed  r-engine ${check.end.rEngine ?? "-"}  replay ${check.end.replay}  rel ${fmt(check.end.rel)}${check.end.v ? `  (with per-body v, max abs ${fmt(check.end.v.abs)})` : ""}`);
	lines.push(`  ${check.pass ? "MATCH" : "DIFFER"} r-engine's log${rule ? " (the rule changes it on purpose; not counted)" : ""}: worst relative ${fmt(check.worst)}${check.problems.length ? ` (${check.problems.join("; ")})` : ""}`);
	if (studioMissing) lines.push(`  Studio: no solve pairs with this one on frame ${step.f} (trace r-engine on the take's own schedule: solve-diff.mjs <scene> --r-engine <exe> --keep <trace>)`);
	if (studio) {
		if (!quiet) {
			lines.push(`  against Studio's solve ${studio.studio}:   Studio | r-engine | replay`);
			for (const it of studio.its) {
				const cellOf = t => `${g(it[t].studio)} | ${g(it[t].rEngine)} | ${g(it[t].replay)}`;
				lines.push(`  ${String(it.al).padStart(3)}  inertial ${cellOf("inertialBefore")} -> ${cellOf("inertialAfter")}`);
				lines.push(`       AL       ${cellOf("alBefore")} -> ${cellOf("alAfter")}`);
			}
			lines.push(`  end maxSpeed  ${g(studio.end.studio)} | ${g(studio.end.rEngine)} | ${g(studio.end.replay)}`);
		}
		const f = studio.first;
		lines.push(`  ${studio.pass ? "MATCH" : "DIFFER"} Studio's solve ${studio.studio} (velocity stage)${f ? `: first at ${f.stage}, ${f.what}: Studio ${g(f.studio)}, replay ${g(f.rEngine)}` : ""}`);
	}
	return lines.join("\n");
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const usage = "usage: node tools/physics/replay.mjs <r-engine-trace.jsonl> [--solve n] [--frame f] [--island i] [--tol 1e-9] [--studio <take.flog[.zst]>] [--studio-tol 1e-6] [--rule <module.mjs>] [--quiet] [--json | --json=<file>]\n" +
		"  The trace comes from R_ENGINE_PHYSICS_SOLVER_TRACE=<file> with R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS=<n> [R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS_FROM=<frame>],\n" +
		"  or from solve-diff.mjs <group/name> --r-engine <exe> --keep <file>, which traces r-engine on the Studio take's own frame schedule.\n" +
		"  --studio compares each replayed solve with Studio's paired solve (solve-diff's pairing and stages, velocity stage only).\n" +
		"  --rule loads overrides for replayStep (default export or `overrides`) to fit a rule offline; r-engine's log is then not a check.";
	let opts, steps, text, studioSolves = null, rEngineSolves = null, overrides = {};
	try {
		opts = parseArgs(process.argv.slice(2));
		if (opts.help) { console.log(usage); process.exit(0); }
		if (opts.rest.length !== 1) throw new Error("give one r-engine trace");
		text = fs.readFileSync(opts.rest[0], "utf8");
		steps = replaySteps(text, opts);
		if (!steps.length) throw new Error("no step with a replay input matches (trace with R_ENGINE_PHYSICS_SOLVER_TRACE_ROWS, from a build with trace.rs Step::replay)");
		if (opts.studio) {
			studioSolves = parseStudioTrace(readStudioTrace(opts.studio));
			if (!studioSolves.length) throw new Error(`${opts.studio} logs no NextGen solve`);
			rEngineSolves = parseREngineTrace(text);
		}
		if (opts.rule) {
			const mod = await import(pathToFileURL(path.resolve(opts.rule)).href);
			overrides = mod.overrides ?? mod.default ?? {};
		}
	} catch (error) {
		console.error(`replay: ${error.message}\n${usage}`);
		process.exit(2);
	}
	let failed = 0, unreadable = 0;
	const out = [];
	for (const step of steps) {
		let result, check, studio = null, studioMissing = false;
		try {
			result = replayStep(step, overrides);
			check = result.covered ? compareStep(step, result, opts.tol) : null;
			if (result.covered && studioSolves) {
				const pair = studioPair(studioSolves, rEngineSolves, step, opts.studioTol);
				const own = rEngineSolves.find(r => r.frame === step.f && r.solve === step.solve && r.island === step.island);
				if (pair && own) studio = compareStudio(pair, own, result, opts.studioTol);
				else studioMissing = true;
			}
		} catch (error) {
			console.error(`replay: solve ${step.solve} f${step.f} island ${step.island}: ${error.stack}`);
			unreadable++;
			continue;
		}
		if ((check && !check.pass && !opts.rule) || studioMissing || (studio && !studio.pass)) failed++;
		if (opts.json !== "-") console.log(report(step, result, check, opts.quiet, { studio, rule: Boolean(opts.rule), studioMissing }));
		out.push({ solve: step.solve, frame: step.f, island: step.island, covered: result.covered, reason: result.reason ?? null,
			solver: result.solver ?? null, check, studio, v: result.v ?? null, maxSpeed: result.maxSpeed ?? null,
			its: result.its?.map(it => ({ ...it, residual: it.residual.map(finiteOrNull), mu: it.mu.map(finiteOrNull) })) ?? null });
	}
	if (opts.json === "-") console.log(JSON.stringify(out));
	else if (opts.json) fs.writeFileSync(opts.json, JSON.stringify(out, null, 1));
	if (opts.json !== "-") console.log(`${steps.length} step(s), ${failed} differ`);
	if (unreadable) console.error(`replay: ${unreadable} step(s) could not be replayed from their input`);
	process.exit(unreadable ? 2 : failed ? 1 : 0);
}
