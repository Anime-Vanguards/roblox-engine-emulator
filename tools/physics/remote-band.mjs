// Loopback remote views (Studio 0.749, OWNERSHIP-O). A side shows a body the other side simulates through Studio's
// adaptive receive buffer: the server sees a client-owned body about 17 frames late, a client sees a server-owned body
// about 8 of its own frames late, holding the spawn pose until the first arrival and the last pose at a handover. The
// delay differs by about 3 frames between sessions and drifts within one, so a frame-exact score there measures noise.
// Each side is scored exactly where it simulates the body (the owner's view); its remote view is checked against a
// band instead: at frame f it must lie within the poses the owner showed d frames earlier, for d between the lags
// Studio showed in that direction (remote-band.json), or no further outside it than a Studio take is near that frame.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
export const bandFile = path.join(here, "remote-band.json");
// Owner inference: the remote view is a delayed copy of the owner's, within this distance (Studio's interpolation
// keeps within 0.03 stud of the copy at 4 studs/s) plus half a frame's travel; a lag outside 1..maxLag is no owner.
const matchStuds = 0.05, maxLag = 30, searchLag = 40, agreeStuds = 1e-6;
// A remote view that does not move for a frame while its owner does is holding a pose, not showing a lagged one.
const stillStuds = 1e-9;
// The owner's travel per frame from which a lag counts towards the band (1.8 studs/s).
const measureStep = 0.03;
// How far (frames) Studio's own excursion outside the band at one frame excuses r-engine's at another.
const envelopeFrames = 2;

const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);

// Positions of one label in one side's trace, by frame (null where absent or gone).
export function positions(trace, label, frames) {
	const item = trace.items.get(label);
	if (!item || item.kind !== "f") return null;
	const out = new Array(frames + 1).fill(null);
	for (const [f, row] of item.rows) if (row) out[f] = [row[0], row[1], row[2]];
	return out.some(Boolean) ? out : null;
}

function firstIndex(p) { return p.findIndex(Boolean); }
function clampedAt(p, first, t) { return p[Math.max(first, Math.min(t, p.length - 1))]; }

// The lag d in 0..searchLag at which `view` at f best matches `owner` at f-d (the owner's first pose before it existed).
function bestLag(view, owner, ownerFirst, f) {
	let lag = null, residual = Infinity;
	for (let d = 0; d <= searchLag; d++) {
		const o = clampedAt(owner, ownerFirst, f - d);
		if (!o) continue;
		const r = dist(view[f], o);
		if (r < residual - 1e-12) { residual = r; lag = d; }
	}
	return { lag, residual };
}

// Per frame: which side simulates the body in one take, from which view follows the other.
// Returns { owner: Array<"server"|"client"|null>, lags: [{ frame, remote, lag, still }], unknown: frames where the
// views disagree and neither trails the other }.
export function inferOwners(server, client, frames) {
	const owner = new Array(frames + 1).fill(null), lags = [], unknown = [];
	const fs0 = firstIndex(server), fc0 = firstIndex(client);
	for (let f = Math.max(fs0, fc0); f <= frames; f++) {
		const s = server[f], c = client[f];
		if (!s || !c || dist(s, c) <= agreeStuds) continue;
		const step = f > 0 ? Math.max(server[f - 1] ? dist(s, server[f - 1]) : 0, client[f - 1] ? dist(c, client[f - 1]) : 0) : 0;
		const tolerance = matchStuds + step / 2;
		const clientBehind = bestLag(client, server, fs0, f), serverBehind = bestLag(server, client, fc0, f);
		const pick = clientBehind.residual <= serverBehind.residual ? ["client", clientBehind, client] : ["server", serverBehind, server];
		const [remote, fit, view] = pick;
		if (fit.residual > tolerance || fit.lag < 1 || fit.lag > maxLag) { unknown.push(f); continue; }
		owner[f] = remote === "client" ? "server" : "client";
		const still = f > 0 && view[f - 1] != null && dist(view[f], view[f - 1]) <= stillStuds;
		// (a lag is measured only where it is well determined: the owner travels a clear distance per frame then, and the
		// view lies within half of it from the delayed pose; a slow body fits many lags)
		const ownerView = remote === "client" ? server : client, ownerFirst = remote === "client" ? fs0 : fc0;
		const at = clampedAt(ownerView, ownerFirst, f - fit.lag), before = clampedAt(ownerView, ownerFirst, f - fit.lag - 1);
		const travel = at && before ? dist(at, before) : 0;
		const measured = !still && travel >= measureStep && fit.residual <= travel / 2;
		lags.push({ frame: f, remote, lag: fit.lag, still, measured });
	}
	return { owner, lags, unknown };
}

// A scene names the owner where the views cannot: PH.note("owner:<label>", "server" | "client" | "none") on either
// side holds from its frame until the next such note. It applies only to frames whose owner the lag leaves unknown;
// "none" keeps them exact on both sides (and no longer counts them as unknown).
export const ownerNotePrefix = "owner:";
function notedOwners(traces, label, frames) {
	const notes = traces.flatMap(t => t?.notes?.get(ownerNotePrefix + label) ?? []).sort((a, b) => a.frame - b.frame);
	if (!notes.length) return null;
	const out = new Array(frames + 1).fill(undefined);
	let at = 0, value;
	for (let f = 0; f <= frames; f++) {
		while (at < notes.length && notes[at].frame <= f) value = String(notes[at++].value);
		out[f] = value;
	}
	return out;
}

// Every label traced as a body on both sides of a loopback scene (and shown by both as one body: some take infers an
// owner, or the scene notes one), with each take's owners by frame. remote[side] maps label -> Set of frames where
// that side shows the body another side simulates, in any take; unknown maps label -> Set of frames where the views
// disagree, the lag names no owner and no note does: those stay in the exact comparison on both sides.
export function remoteViews(s, decodedBySide) {
	const result = { labels: {}, remote: { server: new Map(), client: new Map() }, unknown: new Map() };
	if (s.context !== "loopback" || !decodedBySide.server || !decodedBySide.client) return result;
	const takes = decodedBySide.server.length;
	const labels = [...decodedBySide.server[0].items.keys()].filter(label => decodedBySide.client[0].items.has(label));
	const add = (map, label, frame) => { const frames = map.get(label) ?? new Set(); frames.add(frame); map.set(label, frames); };
	for (const label of labels) {
		const perTake = [];
		let noted = false;
		for (let t = 0; t < takes; t++) {
			const ps = positions(decodedBySide.server[t], label, s.frames), pc = positions(decodedBySide.client[t], label, s.frames);
			if (!ps || !pc) { perTake.push(null); continue; }
			const take = inferOwners(ps, pc, s.frames);
			const notes = notedOwners([decodedBySide.server[t], decodedBySide.client[t]], label, s.frames);
			if (notes) {
				noted = true;
				take.noted = [];
				take.unknown = take.unknown.filter(f => {
					const o = notes[f];
					if (o === "server" || o === "client") { take.owner[f] = o; take.noted.push({ frame: f, remote: o === "server" ? "client" : "server" }); return false; }
					return o !== "none";
				});
			}
			perTake.push(take);
		}
		if (!noted && !perTake.some(t => t?.lags.length)) continue;
		result.labels[label] = perTake;
		for (const take of perTake) {
			for (const { frame, remote } of [...(take?.lags ?? []), ...(take?.noted ?? [])]) add(result.remote[remote], label, frame);
			for (const frame of take?.unknown ?? []) add(result.unknown, label, frame);
		}
	}
	// (a frame another take names an owner for is masked, not left exact)
	for (const [label, frames] of result.unknown) {
		for (const side of ["server", "client"]) for (const f of result.remote[side].get(label) ?? []) frames.delete(f);
		if (!frames.size) result.unknown.delete(label);
	}
	return result;
}

// The row's unknown-owner frames: { frames, bodies: { <label>: frames } }, or null when there are none.
export function unknownOwners(views) {
	if (!views?.unknown.size) return null;
	const bodies = Object.fromEntries([...views.unknown].map(([label, frames]) => [label, frames.size]));
	return { frames: Object.values(bodies).reduce((a, b) => a + b, 0), bodies };
}

// Lags at frames where the remote view moves (holds excluded), by direction: "server" = the server's view trails.
export function measuredLags(views) {
	const out = { server: [], client: [] };
	for (const perTake of Object.values(views.labels)) for (const take of perTake) for (const l of take?.lags ?? []) if (l.measured) out[l.remote].push(l.lag);
	return out;
}

// One solver's section of remote-band.json: { server, client }, each { lo, hi, ... } or null (no lags measured).
const bands = new Map();
export function readBand(solverName, file = bandFile) {
	const key = file + "|" + solverName;
	if (bands.has(key)) return bands.get(key);
	const section = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8"))[solverName] ?? null : null;
	for (const side of ["server", "client"]) {
		const r = section?.[side];
		if (r != null && (!Number.isInteger(r.lo) || !Number.isInteger(r.hi) || r.lo < 1 || r.hi < r.lo)) throw new Error(`${file}: ${solverName}.${side} needs integer lo and hi, 1 <= lo <= hi`);
	}
	bands.set(key, section);
	return section;
}

// How far `view` at frame f lies outside the per-axis box of the owner's poses at f-d, d in [lo, hi]. `owner` is the
// composite trajectory: at each frame, the view of the side that simulated the body then.
function excess(view, owner, ownerFirst, f, lo, hi) {
	const min = [Infinity, Infinity, Infinity], max = [-Infinity, -Infinity, -Infinity];
	for (let d = lo; d <= hi; d++) {
		const o = clampedAt(owner, ownerFirst, f - d);
		if (!o) continue;
		for (let k = 0; k < 3; k++) { if (o[k] < min[k]) min[k] = o[k]; if (o[k] > max[k]) max[k] = o[k]; }
	}
	if (min[0] === Infinity) return Infinity;
	let sum = 0;
	for (let k = 0; k < 3; k++) { const e = view[f][k] < min[k] ? min[k] - view[f][k] : view[f][k] > max[k] ? view[f][k] - max[k] : 0; sum += e * e; }
	return Math.sqrt(sum);
}

// The composite owner trajectory of one take (or r-engine's run) from both views and the owners by frame. A frame with no
// owner takes the server's view (both views agree there in Studio).
function composite(server, client, owners, frames) {
	const out = new Array(frames + 1).fill(null);
	let last = "server";
	for (let f = 0; f <= frames; f++) {
		if (owners[f]) last = owners[f];
		out[f] = (last === "client" ? client[f] : server[f]) ?? server[f] ?? client[f];
	}
	return out;
}

// The owners by frame across takes: a frame takes the owner the takes agree on, else the first take's.
function ownersAcross(perTake, frames) {
	const out = new Array(frames + 1).fill(null);
	for (let f = 0; f <= frames; f++) for (const take of perTake) if (take?.owner[f]) { out[f] = take.owner[f]; break; }
	return out;
}

// The band check of one label, per side that shows it remotely: r-engine's view is checked against the band around r-engine's
// own owner view, frame by frame, with Studio's own distance from its band near that frame as the tolerance.
// truthPositions holds each take's { server, client } positions; rEngineServer and rEngineClient are r-engine's, from one run.
// band is the solver's section of remote-band.json. Returns { server?, client? }, each
// { owner: [[frame, side]...], frames, lag: per take [min, max] or null, allowed, status: "within"|"outside", worst? }.
export function bandCheck(s, label, views, truthPositions, rEngineServer, rEngineClient, band) {
	const perTake = views.labels[label], frames = s.frames;
	const owners = ownersAcross(perTake, frames), out = {};
	for (const side of ["server", "client"]) {
		const remoteFrames = [...(views.remote[side].get(label) ?? [])].sort((a, b) => a - b);
		if (!remoteFrames.length) continue;
		const lags = perTake.map(t => {
			const v = (t?.lags ?? []).filter(l => l.remote === side && !l.still).map(l => l.lag);
			return v.length ? [Math.min(...v), Math.max(...v)] : null;
		});
		const result = { owner: segments(owners), frames: remoteFrames.length, lag: lags };
		const range = band?.[side];
		if (!range) { out[side] = { ...result, allowed: null, status: "outside", worst: { reason: "no measured lag band in this direction" } }; continue; }
		// Distance outside the band at each remote frame (0 where the view is absent).
		const excessAt = (server, client, ownersBy) => {
			const owner = composite(server, client, ownersBy, frames), first = firstIndex(owner), view = side === "server" ? server : client;
			return remoteFrames.map(f => view[f] ? excess(view, owner, first, f, range.lo, range.hi) : 0);
		};
		// Studio leaves the band too, for a few frames at a handover or after a hold; r-engine may only where a take does, by
		// as much, within envelopeFrames of it (+1e-3 stud).
		const studio = truthPositions.map((t, i) => t.server && t.client ? excessAt(t.server, t.client, perTake[i]?.owner ?? owners) : null).filter(Boolean);
		const allowedAt = remoteFrames.map(f => {
			let most = 0;
			for (let k = 0; k < remoteFrames.length; k++) if (Math.abs(remoteFrames[k] - f) <= envelopeFrames) for (const take of studio) most = Math.max(most, take[k]);
			return most + 1e-3;
		});
		let worst = null;
		if (!rEngineServer || !rEngineClient) worst = { frame: null, distance: null, reason: "r-engine traced the body on one side only" };
		else excessAt(rEngineServer, rEngineClient, owners).forEach((e, j) => {
			if (e > allowedAt[j] && (!worst || e - allowedAt[j] > worst.distance - worst.allowed)) worst = { frame: remoteFrames[j], distance: e, allowed: allowedAt[j] };
		});
		out[side] = { ...result, allowed: Math.max(...allowedAt), status: worst ? "outside" : "within", ...(worst ? { worst } : {}) };
	}
	return out;
}

// Every remote view of a loopback scene checked against the band: { server?, client? } per side, each
// { bodies: { <label>: check }, frames, status } (status "outside" when any body is), plus the row summary
// { status: "pass"|"fail", bodies, frames }. null when the scene shows no body remotely.
export function scoreRemoteViews(s, views, decodedBySide, rEngineBySide, band) {
	const labels = Object.keys(views.labels);
	if (!labels.length) return null;
	const sides = {};
	for (const label of labels) {
		const truthPositions = decodedBySide.server.map((t, i) => ({ server: positions(t, label, s.frames), client: positions(decodedBySide.client[i], label, s.frames) }));
		const checks = bandCheck(s, label, views, truthPositions, positions(rEngineBySide.server, label, s.frames), positions(rEngineBySide.client, label, s.frames), band);
		for (const [side, check] of Object.entries(checks)) {
			const entry = sides[side] ??= { bodies: {}, frames: 0, status: "within" };
			entry.bodies[label] = check;
			entry.frames += check.frames;
			if (check.status === "outside") entry.status = "outside";
		}
	}
	const all = Object.values(sides);
	if (!all.length) return null;
	return { sides, row: { status: all.some(e => e.status === "outside") ? "fail" : "pass", bodies: new Set(all.flatMap(e => Object.keys(e.bodies))).size, frames: all.reduce((n, e) => n + e.frames, 0) } };
}

// Owners by frame as [frame, owner] runs.
function segments(owners) {
	const out = [];
	for (let f = 0; f < owners.length; f++) if (owners[f] && owners[f] !== out.at(-1)?.[1]) out.push([f, owners[f]]);
	return out;
}

// p5..p95 of the well-determined lags, one frame wider each way: handover transitions and the catch-up after a hold
// give a few lags far outside the session delay, and those count against a scene's own tolerance instead.
export function bandFromLags(lags) {
	const sorted = [...lags].sort((a, b) => a - b), at = p => sorted[Math.min(sorted.length - 1, Math.floor(p * sorted.length))];
	return sorted.length ? { lo: Math.max(1, at(0.05) - 1), hi: at(0.95) + 1, frames: sorted.length, p5: at(0.05), p50: at(0.5), p95: at(0.95) } : null;
}

// node tools/physics/remote-band.mjs measure: remote-band.json from every loopback scene's truth, per solver.
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	if (process.argv[2] !== "measure") { console.error("Usage: node tools/physics/remote-band.mjs measure"); process.exit(2); }
	const { useSolver, scenarios } = await import("./scenario.mjs");
	const { readTruth, decode, cacheDirectory, truthPath, atomic, useExpected } = await import("./truth.mjs");
	const out = { rule: "lags at frames where the remote view moves and the owner travels at least " + measureStep + " stud a frame; lo/hi = p5 - 1 and p95 + 1; server = the server's view trails (client-owned bodies), client = the client's view trails, in each side's own frames, as Studio counts them (its client case starts about 3 frames after the server's; r-engine starts both together until it has a receive buffer); scenes: each take's measured lags as min-median-max" };
	for (const solverName of ["nextgen", "legacy"]) {
		useSolver(solverName);
		useExpected(solverName);
		const lags = { server: [], client: [] }, scenes = {};
		for (const s of scenarios().filter(x => x.context === "loopback" && fs.existsSync(truthPath(x)))) {
			let truth;
			try { truth = readTruth(s); } catch { continue; } // (stale or archive-only without the archive: not scored either)
			const views = remoteViews(s, { server: decode(s, truth, "server", cacheDirectory()), client: decode(s, truth, "client", cacheDirectory()) });
			const perTake = { server: [], client: [] };
			for (const take of Object.values(views.labels)) take.forEach((t, i) => {
				for (const l of t?.lags ?? []) if (l.measured) (perTake[l.remote][i] ??= []).push(l.lag);
			});
			for (const side of ["server", "client"]) {
				const takes = perTake[side].map(v => v ? `${Math.min(...v)}-${median(v)}-${Math.max(...v)}` : "-");
				if (takes.some(v => v !== "-")) (scenes[s.name] ??= {})[side] = takes.join(" ");
				lags[side].push(...perTake[side].flat().filter(v => v != null));
			}
		}
		out[solverName] = { server: bandFromLags(lags.server), client: bandFromLags(lags.client), scenes };
	}
	atomic(bandFile, JSON.stringify(out, null, "\t") + "\n");
	for (const solverName of ["nextgen", "legacy"]) console.log(solverName, JSON.stringify({ server: out[solverName].server, client: out[solverName].client }));
}

function median(v) { const s = [...v].sort((a, b) => a - b); return s[Math.floor(s.length / 2)]; }
