import test from "node:test";
import assert from "node:assert/strict";
import {
	FIXED, num, rmax, rmin, clamp, signum, cholesky, invert6, pcrDot, pcrSolve, stepFraction, positiveCurvature, angularPoint,
	angularImpulse, linearizePivot, replayStep, compareStep, replaySteps, parseArgs, jv, forceLaw,
	compareStudio, replayedSolve, studioPair,
} from "./replay.mjs";
import { parseREngineTrace } from "./solve-diff.mjs";

// A trace step around a synthetic replay input, numbers written as trace.rs `exact` writes them.
const exact = x => (Number.isFinite(x) ? x : Number.isNaN(x) ? "NaN" : x > 0 ? "Infinity" : "-Infinity");
const deep = x => (Array.isArray(x) ? x.map(deep) : typeof x === "number" ? exact(x)
	: x && typeof x === "object" ? Object.fromEntries(Object.entries(x).map(([k, v]) => [k, deep(v)])) : x);
const I3 = [1, 0, 0, 0, 1, 0, 0, 0, 1];
const body = ({ m = 1, inertia = 1, v = [0, 0, 0, 0, 0, 0], vt = v }) => ({
	m, invM: 1 / m, inertia: I3.map(x => x * inertia), invInertia: I3.map(x => x / inertia), v, v0: v, vt,
});
function row(o) {
	const rho = o.rho ?? 250;
	const alpha = o.alpha ?? 0;
	return {
		kind: "Bounded", local: [null, 0], j: [[0, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 0]], target: 0, lo: -Infinity, hi: Infinity, alpha, rho,
		k: 1 / (1 / rho + alpha), mu: 0, friction: 0, joint: true, exits: false, left: false, axes: 1, curved: false, mass: 1, force: 0,
		lagged: 0, boundary: 0, sign: 1, active: true, angular: false, rigid: false, scale: 250, p: 0, h: [0, 0, 0], body: [null, 0],
		owner: "1:0", block: 0, distance: false, logged: "AsSolved", ...o,
	};
}
function step({ bodies, rows, pivots = [], distances = [], dt = 1 / 60, switches = {} }) {
	const stride = Math.round(240 * dt);
	return {
		solver: "nextgen", f: 1, island: 0, solve: 7, dt,
		stages: { velocity: { budgets: { al: 7 * stride, newton: 1, linear: 30 * stride } } },
		replay: deep({ float32: false, switches: { distanceProjector: true, forceFlat: true, dualAfterCut: false, slackExitIterate: 2,
			penaltyMax: 1e9, linearRelative: 0.01, linearAbsolute: 0.001, ...switches }, bodies, rows, pivots, distances }),
	};
}
// The step's log as r-engine would write it, from a replay: each dual iteration's rows and the end.
function logged(s, result) {
	s.stages.velocity.its = result.its.map(it => ({ al: it.al, kkt: it.kkt, newton: { iterations: it.newton.iterations },
		obj: { inertial_term_before: it.obj.inertialBefore, inertial_term_after: it.obj.inertialAfter, constraint_al_before: it.obj.alBefore,
			constraint_al_after: it.obj.alAfter }, error: it.error,
		rows: { residual: it.residual.map(x => (Number.isFinite(x) ? x : null)), mu: it.mu.map(x => (Number.isFinite(x) ? x : null)) } }));
	s.end = { maxSpeed: result.maxSpeed, maxCorr: 0, maxDisp: 0 };
	return s;
}

test("trace numbers read back, ±∞ and NaN from their strings", () => {
	assert.equal(num("Infinity"), Infinity);
	assert.equal(num("-Infinity"), -Infinity);
	assert.ok(Number.isNaN(num("NaN")));
	assert.ok(Number.isNaN(num(null)));
	assert.equal(num(1.0000000000000002), 1.0000000000000002);
	assert.equal(num(JSON.parse("[1e-7]")[0]), 1e-7);
	const s = step({ bodies: [body({})], rows: [row({ lo: -Infinity, hi: Infinity })] });
	const text = JSON.stringify(s);
	assert.match(text, /"lo":"-Infinity","hi":"Infinity"/);
	const [back] = replaySteps(`not json\n${text}\n`);
	const result = replayStep(back);
	assert.equal(result.state.rows[0].lo, -Infinity);
	assert.equal(result.state.rows[0].hi, Infinity);
	assert.equal(result.state.rows[0].local[0], FIXED);
});

test("Rust's f64 max, min, clamp and signum", () => {
	assert.equal(rmax(NaN, 2), 2);
	assert.equal(rmax(2, NaN), 2);
	assert.equal(rmin(NaN, -1), -1);
	assert.ok(Number.isNaN(clamp(NaN, 0, 1)));
	assert.equal(clamp(-3, -1, 1), -1);
	assert.equal(signum(0), 1);
	assert.equal(signum(-0), -1);
	assert.equal(signum(-2), -1);
	assert.ok(Number.isNaN(signum(NaN)));
});

test("Cholesky solves a small SPD system by hand", () => {
	const a = [4, 2, 2, 3], b = [2, 1];
	assert.ok(cholesky(a, b, 2));
	assert.deepEqual(b, [0.5, 0]);
	const singular = [1, 2, 2, 4], c = [1, 1];
	assert.equal(cholesky(singular, c, 2), false);
	assert.deepEqual(c, [1, 1]);
});

test("the 6x6 block inverse is exact on a diagonal and an inverse on a dense block", () => {
	const diagonal = new Array(36).fill(0);
	[2, 4, 8, 0.5, 0.25, 16].forEach((d, i) => { diagonal[7 * i] = d; });
	const inverse = invert6(diagonal);
	[0.5, 0.25, 0.125, 2, 4, 0.0625].forEach((d, i) => assert.ok(Math.abs(inverse[7 * i] - d) <= 2e-16 * d));
	const block = Array.from({ length: 36 }, (_, k) => (Math.floor(k / 6) + 1) * ((k % 6) + 1) + (Math.floor(k / 6) === k % 6 ? 0.125 : 0));
	const inv = invert6(block);
	for (let r = 0; r < 6; r++) for (let c = 0; c < 6; c++) {
		let s = 0;
		for (let k = 0; k < 6; k++) s += block[6 * r + k] * inv[6 * k + c];
		assert.ok(Math.abs(s - (r === c ? 1 : 0)) < 1e-9, `${r}${c}: ${s}`);
		assert.equal(inv[6 * r + c], inv[6 * c + r]);
	}
	const bad = [...block];
	bad[0] = -1;
	assert.equal(invert6(bad), null);
});

test("PCR's dot keeps four lanes, as linear.rs does", () => {
	const a = [1e16, 1, -1e16, 1, 3], b = [1, 1, 1, 1, 1];
	// Lanes (1e16, 1, −1e16, 1) sum pairwise to 1e16 + (−1e16) = 0, then the tail 3; in order it would be 1 + 3.
	assert.equal(pcrDot(a, b), 3);
	let sequential = 0;
	for (let i = 0; i < 5; i++) sequential += a[i] * b[i];
	assert.equal(sequential, 4);
});

test("PCR and Cholesky solve the same stiff chain (linear.rs test)", () => {
	const n = 12;
	const a = new Array(n * n).fill(0);
	for (let i = 0; i < n; i++) {
		a[i * n + i] = 2 + 1000 * (i + 1 < n ? 1 : 0) + (i > 0 ? 1000 : 0);
		if (i + 1 < n) { a[i * n + i + 1] = -1000; a[(i + 1) * n + i] = -1000; }
	}
	const b = Float64Array.from({ length: n }, (_, i) => Math.sin(i * 0.37));
	const x = Float64Array.from(b);
	assert.ok(cholesky([...a], x, n));
	const y = new Float64Array(n);
	const result = pcrSolve(n, b, y, { relative: 1e-12, absolute: 0, cap: 200 }, (r, z) => { for (let i = 0; i < n; i++) z[i] = r[i] / a[i * n + i]; },
		(v, out) => { for (let i = 0; i < n; i++) { let s = 0; for (let k = 0; k < n; k++) s += a[i * n + k] * v[k]; out[i] = s; } });
	assert.ok(result.iterations <= n + 1, `${result.iterations} iterations`);
	for (let i = 0; i < n; i++) assert.ok(Math.abs(x[i] - y[i]) <= 1e-9 * Math.max(Math.abs(x[i]), 1));
});

test("the backtracking fraction (linear.rs test cases)", () => {
	assert.equal(stepFraction(1e-200, [1e200, 0, 0]), 0);
	assert.equal(stepFraction(1, [0, 0, 1]), 0.5);
	assert.equal(stepFraction(1, [0, 0, 0]), 1);
	assert.equal(stepFraction(NaN, [1, 0, 0]), 0);
});

test("the loaded point's curvature (point.rs tests)", () => {
	const mv = (m, v) => m.map(r => r[0] * v[0] + r[1] * v[1] + r[2] * v[2]);
	assert.deepEqual(mv(positiveCurvature([1, 0, 0], [1, 0, 0]), [0, 0, 1]), [0, 0, 1]);
	assert.deepEqual(positiveCurvature([1, 0, 0], [-1, 0, 0]).flat().map(Math.abs), new Array(9).fill(0));
	const lever = [0.3, -0.5, 0.8];
	const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
	const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
	for (const impulse of [lever.map(x => 2 * x), lever.map(x => -3 * x), [1, 0.25, -0.5], [-1, -0.25, 0.5]]) {
		const positive = positiveCurvature(lever, impulse);
		for (const d of [[1, 0, 0], [0, 1, 0], [0, 0, 1], lever, impulse, cross(lever, impulse)]) {
			const signed = -dot(impulse, cross(d, cross(d, lever)));
			assert.ok(dot(d, mv(positive, d)) + 1e-14 >= Math.max(signed, 0));
		}
		const t = cross(lever, impulse);
		assert.ok(Math.abs(dot(t, mv(positive, t)) - Math.max(dot(lever, impulse), 0) * dot(t, t)) < 1e-14);
	}
});

test("an offset point's impulse map: J(ω)ω carries the quadratic term twice", () => {
	// J(ω)·ω = r×ω... evaluated through angular_impulse: Σ_axis ω·aᵢ·eᵢ = ω×r + 2·½dt ω×(ω×r) (the point's advance).
	const lever = [0.2, 1, -0.4], spin = [0.7, -1.3, 2.1], dt = 1 / 60;
	const point = angularPoint(lever, spin, dt);
	const moved = [0, 1, 2].map(i => { const a = angularImpulse(point, [[1, 0, 0], [0, 1, 0], [0, 0, 1]][i]); return a[0] * spin[0] + a[1] * spin[1] + a[2] * spin[2]; });
	const linear = [spin[1] * lever[2] - spin[2] * lever[1], spin[2] * lever[0] - spin[0] * lever[2], spin[0] * lever[1] - spin[1] * lever[0]];
	for (let i = 0; i < 3; i++) assert.ok(Math.abs(moved[i] - (linear[i] + 2 * point.quadratic[i])) < 1e-12);
});

test("a soft spring row (Kind::Force) lands on the implicit closed form, and a force hook replaces its law", () => {
	const dt = 1 / 60, m = 2, stiffness = 400, damping = 5, extension = 0.3;
	const k = dt * (damping + dt * stiffness), alpha = dt * stiffness * extension, vt = -3;
	const spring = row({ kind: "Force", j: [[0, 0, 0, 0, 0, 0], [0, 1, 0, 0, 0, 0]], k, alpha, rho: 0, lo: -Infinity, hi: Infinity });
	const s = step({ bodies: [body({ m, v: [0, 0, 0, 0, 0, 0], vt: [0, vt, 0, 0, 0, 0] })], rows: [spring], dt });
	const result = replayStep(s);
	// m(v − ṽ) = −(α + k v)  ⇒  v = (m ṽ − α)/(m + k): one Newton step solves it, and every later one stays.
	const v = (m * vt - alpha) / (m + k);
	assert.ok(Math.abs(result.v[0][1] - v) < 1e-12, `${result.v[0][1]} vs ${v}`);
	assert.ok(Math.abs(result.its.at(-1).mu[0] - -(alpha + k * v)) < 1e-12);
	// Twice the stiffness through the hook.
	const hooked = replayStep(s, { force: (eq, { jv: value }) => forceLaw({ ...eq, k: 2 * eq.k }, value) });
	const v2 = (m * vt - alpha) / (m + 2 * k);
	assert.ok(Math.abs(hooked.v[0][1] - v2) < 1e-12, `${hooked.v[0][1]} vs ${v2}`);
});

test("a saturated soft row applies its full bound (forceFlat), and the curvature rule with it off", () => {
	const dt = 1 / 60, m = 2, hi = 0.01;
	const spring = row({ kind: "Force", j: [[0, 0, 0, 0, 0, 0], [0, 1, 0, 0, 0, 0]], k: 50, alpha: 4, rho: 0, lo: -hi, hi });
	const s = step({ bodies: [body({ m, vt: [0, -3, 0, 0, 0, 0] })], rows: [spring], dt });
	const flat = replayStep(s);
	// free = −(α + k·Jv) ≈ 146 ≫ hi: the row pushes up by its bound.
	assert.ok(Math.abs(flat.v[0][1] - (-3 + hi / m)) < 1e-12, `${flat.v[0][1]}`);
	const curved = replayStep(s, { switches: { forceFlat: false } });
	assert.ok(Math.abs(curved.v[0][1] - (-3 + hi / m)) < 1e-9, `${curved.v[0][1]}`);
});

test("a rigid row converges on its target, a bounded one stops at its bound", () => {
	const r = row({ j: [[0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0]], target: 2 });
	const s = step({ bodies: [body({ m: 3, vt: [-1, 0, 0, 0, 0, 0] })], rows: [r] });
	const result = replayStep(s);
	assert.ok(Math.abs(result.v[0][0] - 2) < 1e-9, `${result.v[0][0]}`);
	assert.ok(Math.abs(result.its.at(-1).mu[0] - 9) < 1e-6, `${result.its.at(-1).mu[0]}`);
	const bounded = step({ bodies: [body({ m: 3, vt: [-1, 0, 0, 0, 0, 0] })], rows: [row({ ...r, lo: -0.6, hi: 0.6 })] });
	const held = replayStep(bounded);
	assert.ok(Math.abs(held.its.at(-1).mu[0] - 0.6) < 1e-12);
	assert.ok(Math.abs(held.v[0][0] - (-1 + 0.6 / 3)) < 1e-9, `${held.v[0][0]}`);
	// A per-iterate hook moves the bound.
	const hooked = replayStep(bounded, { iterate: state => { state.rows[0].hi = 0.3; } });
	assert.ok(Math.abs(hooked.v[0][0] - (-1 + 0.3 / 3)) < 1e-9);
});

test("a contact stops a falling body, and friction holds a slide inside its disc", () => {
	const dt = 1 / 240, g = 196.2, m = 1;
	const v = [4, -10, 0, 0, 0, 0], vt = [4, -10 - g * dt, 0, 0, 0, 0];
	// ρ = max(Penalty·F/240², the point's effective mass): m = 1 here.
	const rho = 1;
	const normal = row({ kind: "Normal", joint: false, j: [[0, 0, 0, 0, 0, 0], [0, 1, 0, 0, 0, 0]], rho, alpha: 1.001e-3, lo: 0, hi: Infinity, friction: 0.5 });
	const t1 = row({ kind: "Tangent", joint: false, j: [[0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0]], rho, alpha: 1.001e-3 });
	const t2 = row({ kind: "TangentSecond", joint: false, j: [[0, 0, 0, 0, 0, 0], [0, 0, 1, 0, 0, 0]], rho, alpha: 1.001e-3 });
	const result = replayStep(step({ bodies: [body({ m, v, vt })], rows: [normal, t1, t2], dt }));
	const end = result.its.at(-1);
	assert.ok(end.mu[0] > 0);
	assert.ok(Math.abs(end.mu[1]) <= 0.5 * end.mu[0] + 1e-15);
	// ρ = m halves the approach per dual iteration: 10.8·0.5⁷ ≈ 0.085 left after the 7 of a 240 Hz step.
	assert.ok(result.v[0][1] < 0 && result.v[0][1] > -0.12, `vy ${result.v[0][1]}`);
	assert.ok(result.v[0][0] < 4, `vx ${result.v[0][0]}`);
});

test("a pin (pivot rows) holds its offset point, relinearized each iterate", () => {
	const dt = 1 / 60;
	const lever = [0, 1, 0];
	const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
	const axes = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
	const rows = axes.map(n => row({ j: [[0, 0, 0, 0, 0, 0], [...n, ...cross(lever, n)]], curved: true }));
	const v = [3, 0, 0, 0, 0, 2], vt = [3, -196.2 * dt, 0, 0, 0, 2];
	const bodies = [body({ m: 1, inertia: 0.5, v, vt })];
	// The dump is taken after the pivots are linearized at v: do the same.
	const state = { rows: rows.map(r => ({ ...r, local: [FIXED, 0], j: r.j.map(j => [...j]) })) };
	const pivot = { at: 0, levers: [[0, 0, 0], lever], target: [0, 0, 0] };
	linearizePivot(pivot, state.rows, [v], dt);
	const dumped = rows.map((r, i) => ({ ...r, j: state.rows[i].j, target: state.rows[i].target }));
	const result = replayStep(step({ bodies, rows: dumped, pivots: [pivot], dt }));
	const w = result.v[0];
	const point = [0, 1, 2].map(i => w[i] + cross([w[3], w[4], w[5]], lever)[i]);
	const end = result.its.at(-1);
	// Each row's residual is the pinned point's relative speed (with the half-step turn): it ends near 0.
	for (const r of end.residual.slice(0, 3)) assert.ok(Math.abs(r) < 1e-4, `${r}`);
	assert.ok(Math.hypot(...point) < 0.2, `point speed ${Math.hypot(...point)}`);
	assert.ok(Math.abs(result.its[0].residual[0]) > 1e-3);
});

test("a rope (distance row) goes taut on a body swinging past it, with and without projector rows", () => {
	const dt = 1 / 60, g = 196.2;
	const axis = [0, -1, 0], length = 5;
	const v = [6, 0, 0, 0, 0, 0], vt = [6, -g * dt, 0, 0, 0, 0];
	const transverse = [0, 1, 2].map(i => {
		const t = [0, 1, 2].map(k => (i === k ? 1 : 0) - axis[i] * axis[k]);
		return [[-t[0], -t[1], -t[2], 0, 0, 0], [t[0], t[1], t[2], 0, 0, 0]];
	});
	const rope = row({ kind: "Normal", lo: 0, hi: Infinity, distance: true, j: [[0, 0, 0, 0, 0, 0], [0, 1, 0, 0, 0, 0]] });
	const distance = { at: 0, axis, inverseRadius: 1 / length, sign: -1, transverse, rows: 3, curvature: dt / length,
		startJ: rope.j, startTarget: 0, geometry: { gap: [0, -length, 0], arms: [[0, 0, 0], [0, 0, 0]], motion: [[[0, 0, 0], [0, 0, 0]], [[0, 0, 0], [0, 0, 0]]], target: 0 } };
	const s = step({ bodies: [body({ m: 1, v, vt })], rows: [rope], distances: [distance], dt });
	for (const distanceProjector of [true, false]) {
		const result = replayStep(s, { switches: { distanceProjector } });
		const end = result.its.at(-1);
		assert.ok(end.mu[0] > 0, "the rope pulls");
		assert.ok(Math.abs(end.residual[0]) < 1e-6, `${distanceProjector}: residual ${end.residual[0]}`);
		// Taut: the radial speed plus the swing's second-order term ½·dt·|v_t|²/L is 0.
		const [vx, vy] = result.v[0];
		assert.ok(Math.abs(-vy + 0.5 * (dt / length) * vx * vx) < 1e-6, `${vx} ${vy}`);
	}
});

test("a three-body chain takes block PCR and agrees with the dense solve", () => {
	const link = (a, b) => row({ local: [a, b], body: [a, b], j: [[-1, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0]], owner: `${a}${b}:0` });
	const rows = [row({ j: [[0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0]], owner: "a:0" }), link(0, 1), link(1, 2)];
	const bodies = [body({ m: 1, vt: [1, 0, 0, 0, 0, 0] }), body({ m: 2, vt: [-2, 0, 0, 0, 0, 0] }), body({ m: 0.5, vt: [3, 0, 0, 0, 0, 0] })];
	const s = step({ bodies, rows });
	const pcr = replayStep(s);
	assert.equal(pcr.solver, "Iterative_PCR");
	assert.ok(pcr.its.some(it => it.newton.iterations > 0));
	const dense = replayStep(s, { dense: true });
	// PCR stops each Newton solve at 1 % of its residual, so the two meet the rigid chain (every body at rest) to the AL's
	// convergence, not to rounding.
	for (let l = 0; l < 3; l++) {
		assert.ok(Math.abs(pcr.v[l][0]) < 1e-4, `pcr body ${l}: ${pcr.v[l][0]}`);
		assert.ok(Math.abs(dense.v[l][0]) < 1e-6, `dense body ${l}: ${dense.v[l][0]}`);
	}
});

test("the check passes a replay against its own log and catches a changed rule", () => {
	const r = row({ j: [[0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0]], target: 2, lo: -0.6, hi: 0.6 });
	const s = step({ bodies: [body({ m: 3, vt: [-1, 0, 0, 0, 0, 0] })], rows: [r] });
	const traced = logged(JSON.parse(JSON.stringify(s)), replayStep(s));
	const same = compareStep(traced, replayStep(traced));
	assert.ok(same.pass, same.problems.join("; "));
	assert.equal(same.worst, 0);
	const changed = compareStep(traced, replayStep(traced, { setup: state => { state.rows[0].hi = 0.5; } }));
	assert.equal(changed.pass, false);
	assert.ok(changed.its.some(it => it.mu.rel > 1e-3));
	assert.ok(changed.end.rel > 1e-3);
});

test("a float32 step is reported, not replayed", () => {
	const result = replayStep({ dt: 1 / 240, replay: { float32: true } });
	assert.equal(result.covered, false);
	assert.match(result.reason, /float32/);
});

test("the CLI's options", () => {
	const o = parseArgs(["t.jsonl", "--solve", "12", "--island", "0", "--json"]);
	assert.deepEqual([o.rest, o.solve, o.island, o.frame, o.json], [["t.jsonl"], 12, 0, null, "-"]);
	assert.equal(parseArgs(["t.jsonl", "--json=out.json"]).json, "out.json");
	assert.throws(() => parseArgs(["--solve"]));
	assert.throws(() => parseArgs(["--frame", "x"]));
});

test("jv skips a fixed end", () => {
	assert.equal(jv({ local: [FIXED, 0], j: [[9, 9, 9, 9, 9, 9], [1, 2, 0, 0, 0, 0]] }, [[1, 1, 0, 0, 0, 0]]), 3);
});

test("a replayed solve is compared with Studio's paired solve as solve-diff compares them, velocity stage only", () => {
	const r = row({ j: [[0, 0, 0, 0, 0, 0], [1, 0, 0, 0, 0, 0]], target: 2, lo: -0.6, hi: 0.6 });
	const s = step({ bodies: [body({ m: 3, vt: [-1, 0, 0, 0, 0, 0] })], rows: [r] });
	const traced = logged(JSON.parse(JSON.stringify(s)), replayStep(s));
	traced.bodies = 1;
	traced.constraints = 1;
	traced.rows = { linear: 1, angular: 0, unilateral: 0 };
	const [own] = parseREngineTrace(JSON.stringify(traced));
	// Studio's solve as parseStudioTrace gives it: the same numbers, its own position stage and end correction.
	const studio = JSON.parse(JSON.stringify({ ...own, solve: 3, position: { inertialAfter: 9 }, end: { ...own.end, maxCorr: 5 } }));
	const result = replayStep(traced);
	const same = compareStudio(studio, own, result);
	assert.equal(same.pass, true, JSON.stringify(same.first));
	assert.equal(same.studio, "3:0");
	assert.equal(same.its.length, result.its.length);
	assert.equal(same.its[0].alAfter.replay, result.its[0].obj.alAfter);
	assert.equal(studioPair([studio], parseREngineTrace(JSON.stringify(traced)), traced), studio);
	assert.equal(studioPair([{ ...studio, frame: 2 }], parseREngineTrace(JSON.stringify(traced)), traced), null);

	// Studio's AL term after iteration 0's Newton step differs: that is the stage named.
	studio.its[0].alAfter = result.its[0].obj.alAfter * (1 + 1e-4) + 1e-6;
	const differ = compareStudio(studio, own, result);
	assert.equal(differ.pass, false);
	assert.deepEqual([differ.first.stage, differ.first.what], ["iteration 0", "AL term after the Newton step"]);
	// A rule that loosens the bound moves the replay off r-engine's log and onto other numbers.
	const ruled = replayStep(traced, { setup: state => { state.rows[0].hi = 0.5; } });
	assert.notEqual(compareStudio(studio, own, ruled).its.at(-1).alAfter.replay, same.its.at(-1).alAfter.replay);
	assert.equal(replayedSolve(own, ruled).end.maxSpeed, ruled.maxSpeed);
	assert.equal(replayedSolve(own, ruled).position, null);
});

test("the CLI's Studio and rule options", () => {
	const o = parseArgs(["t.jsonl", "--studio", "0.flog", "--rule", "fit.mjs", "--studio-tol", "1e-5"]);
	assert.deepEqual([o.rest, o.studio, o.rule, o.studioTol, o.tol], [["t.jsonl"], "0.flog", "fit.mjs", 1e-5, 1e-9]);
	assert.throws(() => parseArgs(["t.jsonl", "--studio"]));
});
