#!/usr/bin/env node
// Groups the diverged rows of a physics board by where each row first leaves Studio, so a fix can target a mechanism
// that many rows share instead of one scene's peak error.
//
//   node tools/physics/clusters.mjs <scoreboard.json | board folder> [--md <file>] [--json <file>] [--top <n>]
//     [--previous <scoreboard.json | board folder>] [--solver nextgen|legacy] [--stages <stages.json>]
//
// For every diverged row it reads the board's first departure (frame, body, component, r-engine's value and every Studio
// take's value) and measures it: the distance to the nearest take in studs (or stud/s, rad/s, quaternion units) and in
// float32 ulps at that magnitude. Rows are grouped in two passes:
//   1. value clusters: rows that leave at the same frame (10 or earlier) in the same component by the same amount
//      (3 significant digits, more than 4 ulps). One shared wrong number across scenes is one mechanism, e.g. resting
//      creep written back as vy = -0.00327 at frame 1.
//   2. shape clusters, for the rest: frame class x component x size class.
// Clusters are ranked by row count. Each one names the lane that owns most of its rows (PLAN-SCALE lanes L1-L8).
// The Stage column: the first differing solver stage solve-diff.mjs --record found for the cluster's scenes that have a
// Studio solver trace, from --stages, or by default stages.json beside the --md file.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

export const COMPONENTS = ["px", "py", "pz", "qx", "qy", "qz", "qw", "vx", "vy", "vz", "wx", "wy", "wz"];

// The domain groups of PLAN-SCALE's "Exact rows today, by domain" table.
export const DOMAIN_GROUPS = [
	["Humanoid", /^(measure-humanoid|controllers|characters)$/],
	["Contacts and shapes", /^(measure-contact|drop|shapes|bounce|material-pairs|rolling|stacking|mesh-shapes)$/],
	["Constraints", /^(measure-constraints|constraint-props|joint-breaks|legacy-joints)$/],
	["Friction", /^friction$/],
	["Movers", /^(movers|measure-movers|mover-props)$/],
	["Fuzz reductions", /^(fuzz-reduce-.*|fuzz)$/],
	["Scenes and games", /^(nextgen-mech.*|quasi-games|games|machines|vehicles|perf.*)$/],
];

export function domainGroup(name) {
	const group = name.split("/")[0];
	return DOMAIN_GROUPS.find(([, re]) => re.test(group))?.[0] ?? "Everything else";
}

// Lanes by scene folder first, then by the scene's name and tags. L1 takes every row whose peak stays under 1e-3.
const LANE_FOLDERS = [
	["L4 humanoid", /^(measure-humanoid|characters|game-moves)$/],
	["controllers", /^controllers$/],
	["L5 friction", /^(friction|rolling|stacking)$/],
	["L2 contacts", /^(measure-contact|drop|shapes|bounce|bounce-pads|material-pairs|mesh-shapes|shape-sizes|tunnelling|terrain)$/],
	["L3 constraints", /^(measure-constraints|constraint-props|joint-breaks|legacy-joints)$/],
	["L6 core", /^(sleep|sleep-age|wake-triggers|assemblies|assembly-apis|kinematic|rigid-holds|gravity)$/],
	["L7 movers", /^(movers|measure-movers|mover-props)$/],
	["L8 events", /^(events|filters|ev-cyl)$/],
];
const LANE_WORDS = [
	["L4 humanoid", /humanoid|walk|climb|r6|r15|jump|ladder/],
	["controllers", /controllermanager|groundcontroller|aircontroller|climbcontroller|swimcontroller/],
	["L7 movers", /movers|linear-?velocity|angular-?velocity|align-?(position|orientation)|alignposition|alignorientation|vector-?force|line-?force|body(velocity|gyro|position|force|thrust|angularvelocity)|rocket|torque\b/],
	["L3 constraints", /hinge|ball-?socket|rope|\brod\b|rodconstraint|spring|prismatic|cylindrical|universal|servo|motor|weld|joint|plane-?constraint|winch|chain|pivot|truss|ragdoll/],
	["L5 friction", /friction|slide|rolling|stack|incline|slope|ice|conveyor|belt/],
	["L6 core", /sleep|wake|kinematic|anchored|assembl|awake|rate|stepping|cadence/],
	["L8 events", /touch|filters?|collision-groups|events?\b|nocollision/],
	["L2 contacts", /contact|drop|bounce|impact|restitution|shape|pile|penetration|wedge|cylinder|ball|block|mesh/],
];

export function laneOf(row, departure) {
	const peak = row.max?.position;
	if (Number.isFinite(peak) && peak < 1e-3) return "L1 bit-exact";
	if (departure && ["events", "notes", "note", "presence"].includes(departure.component)) return "L8 events";
	const group = row.name.split("/")[0];
	const byFolder = LANE_FOLDERS.find(([, re]) => re.test(group));
	if (byFolder) return byFolder[0];
	const words = `${row.name} ${(row.tags ?? []).join(" ")}`.toLowerCase();
	return LANE_WORDS.find(([, re]) => re.test(words))?.[0] ?? "unassigned";
}

const f32 = new Float32Array(1), u32 = new Uint32Array(f32.buffer);
// The gap between |x| (as float32) and the next float32 up.
export function ulp32(x) {
	f32[0] = Math.abs(x);
	const at = f32[0];
	u32[0] += 1;
	return f32[0] - at;
}

const numeric = v => (typeof v === "number" ? v : typeof v === "string" && v.trim() !== "" ? Number(v) : NaN);

// A row's first departure, measured: { side, frame, body, component, r-engine, studio, delta, ulps }. delta and ulps are null
// when the departing field is not a number (events, notes, presence, Humanoid state).
export function firstDeparture(row) {
	const first = row.first;
	if (!first || first.frame == null) return null;
	let component = first.field, rEngine = first.rEngine, takes = first.roblox ?? [];
	if (first.field === "pose and velocities") {
		component = first.outside?.[0] ?? "pose";
		const k = COMPONENTS.indexOf(component);
		rEngine = k >= 0 && Array.isArray(rEngine) ? rEngine[k] : null;
		takes = k >= 0 ? takes.map(t => (Array.isArray(t) ? t[k] : null)) : [];
	}
	const value = numeric(rEngine);
	const studio = (Array.isArray(takes) ? takes : [takes]).map(numeric).filter(Number.isFinite);
	let delta = null, ulps = null, nearest = null;
	if (Number.isFinite(value) && studio.length) {
		nearest = studio.reduce((a, b) => (Math.abs(b - value) < Math.abs(a - value) ? b : a));
		delta = value - nearest;
		const magnitude = Math.max(Math.abs(value), Math.abs(nearest));
		ulps = magnitude > 0 ? delta / ulp32(magnitude) : null;
	}
	return {
		side: first.side ?? row.context, frame: first.frame, body: first.label ?? null, component,
		rEngine: Number.isFinite(value) ? value : rEngine ?? null, studio: nearest ?? (studio.length ? null : takes), delta, ulps,
	};
}

export function frameClass(frame) {
	return frame <= 3 ? `frame ${frame}` : frame <= 10 ? "frames 4-10" : frame <= 60 ? "frames 11-60" : "frames 61+";
}

export function sizeClass(departure) {
	if (departure.delta == null) return "non-numeric";
	if (Math.max(Math.abs(departure.rEngine), Math.abs(departure.studio)) < 1e-6) return "near zero (both < 1e-6)";
	const u = Math.abs(departure.ulps ?? Infinity);
	if (u <= 1.5) return "1 ulp";
	if (u <= 4.5) return "2-4 ulp";
	if (u <= 64.5) return "5-64 ulp";
	const a = Math.abs(departure.delta);
	return a < 1e-5 ? "d < 1e-5" : a < 1e-3 ? "d 1e-5..1e-3" : a < 0.1 ? "d 1e-3..0.1" : "d >= 0.1";
}

// The value-cluster key of a departure, or null when it is ulp noise, late, or not a number.
export function valueKey(departure) {
	if (departure.delta == null || departure.frame > 10) return null;
	if (departure.ulps != null && Math.abs(departure.ulps) <= 4.5) return null;
	if (Math.max(Math.abs(departure.rEngine), Math.abs(departure.studio)) < 1e-6) return null;
	return `${departure.frame}|${departure.component}|${departure.delta.toPrecision(3)}`;
}

export const shapeKey = d => [frameClass(d.frame), d.component, sizeClass(d)].join(" · ");

const fmt = v => (typeof v === "number" ? (v === 0 ? "0" : Math.abs(v) >= 1e-3 && Math.abs(v) < 1e4 ? String(+v.toPrecision(6)) : v.toExponential(3)) : JSON.stringify(v));

// clusterBoard(rows) -> { clusters: [{ id, kind, key, signature, rows: [entry], lanes, groups }], entries }
// entry = { name, context, lane, group, peak, departure }.
export function clusterBoard(rows, { minValueRows = 3 } = {}) {
	const entries = rows.filter(r => r.status === "diverged").map(row => {
		const departure = firstDeparture(row);
		return { name: row.name, context: row.context, lane: laneOf(row, departure), group: domainGroup(row.name), peak: row.max?.position ?? null, departure };
	});
	const byValue = new Map();
	for (const e of entries) {
		const key = e.departure && valueKey(e.departure);
		if (key) (byValue.get(key) ?? byValue.set(key, []).get(key)).push(e);
	}
	const clusters = [], taken = new Set();
	for (const [key, members] of byValue) {
		if (members.length < minValueRows) continue;
		const d = members[0].departure;
		clusters.push({ kind: "value", key, signature: `frame ${d.frame} · ${d.component} · d ${fmt(+key.split("|")[2])}`, rows: members });
		for (const e of members) taken.add(e);
	}
	const byShape = new Map();
	for (const e of entries) {
		if (taken.has(e)) continue;
		const key = e.departure ? shapeKey(e.departure) : "no departure";
		(byShape.get(key) ?? byShape.set(key, []).get(key)).push(e);
	}
	for (const [key, members] of byShape) clusters.push({ kind: "shape", key, signature: key, rows: members });
	clusters.sort((a, b) => b.rows.length - a.rows.length || (a.kind === b.kind ? 0 : a.kind === "value" ? -1 : 1) || a.key.localeCompare(b.key));
	clusters.forEach((c, i) => {
		c.id = `${c.kind === "value" ? "V" : "S"}${i + 1}`;
		c.lanes = tally(c.rows.map(e => e.lane));
		c.groups = tally(c.rows.map(e => e.group));
		c.bodies = tally(c.rows.map(e => (e.departure?.body ?? "-").replace(/\d+$/, "#")));
	});
	return { clusters, entries };
}

function tally(values) {
	const counts = new Map();
	for (const v of values) counts.set(v, (counts.get(v) ?? 0) + 1);
	return [...counts].sort((a, b) => b[1] - a[1] || String(a[0]).localeCompare(String(b[0])));
}

// PLAN-SCALE section 6.
export function boardMetrics(rows, previousRows = null) {
	const good = r => r.status === "exact" || r.status === "within-spread";
	const diverged = rows.filter(r => r.status === "diverged");
	const status = Object.fromEntries(tally(rows.map(r => r.status)));
	const groups = new Map();
	for (const r of rows) {
		const g = domainGroup(r.name), entry = groups.get(g) ?? groups.set(g, { rows: 0, exact: 0 }).get(g);
		entry.rows++;
		if (r.status === "exact") entry.exact++;
	}
	const metrics = {
		rows: rows.length, status,
		exactOrWithin: rows.filter(good).length,
		near: diverged.filter(r => Number.isFinite(r.max?.position) && r.max.position < 1e-3).length,
		departAfter10: diverged.filter(r => (r.first?.frame ?? -1) > 10).length,
		byGroup: [...DOMAIN_GROUPS.map(([g]) => g), "Everything else"].map(g => ({ group: g, ...(groups.get(g) ?? { rows: 0, exact: 0 }) })),
		closed: null,
	};
	if (previousRows) {
		const before = new Map(previousRows.map(r => [`${r.name}|${r.context}`, r]));
		const closed = [], lost = [];
		for (const r of rows) {
			const b = before.get(`${r.name}|${r.context}`);
			if (!b) continue;
			if (good(r) && !good(b)) closed.push({ name: r.name, lane: laneOf(b, firstDeparture(b)) });
			if (!good(r) && good(b)) lost.push(r.name);
		}
		metrics.closed = { total: closed.length, byLane: tally(closed.map(c => c.lane)), lost, rows: closed };
	}
	return metrics;
}

export function readBoard(target, solver = "nextgen") {
	let file = target;
	if (fs.statSync(file).isDirectory()) {
		const nested = path.join(file, solver, "scoreboard.json");
		file = fs.existsSync(nested) ? nested : path.join(file, "scoreboard.json");
	}
	const board = JSON.parse(fs.readFileSync(file, "utf8"));
	if (!Array.isArray(board.rows)) throw new Error(`${file}: not a board with rows (a paired board? pass its folder)`);
	return { file, board };
}

const cell = s => String(s).replace(/\\/g, "\\\\").replace(/\|/g, "\\|");

// A cluster's Stage cell: its scenes' recorded first stages by count, e.g. "row set 2, position stage 1 (3 of 41 scenes
// traced)". Takes whose trace moved their physics before the first difference are left out and counted.
export function stageCell(cluster, stages) {
	if (!stages) return "-";
	const counts = new Map();
	let traced = 0, moved = 0;
	const names = [...new Set(cluster.rows.map(e => e.name))];
	for (const name of names) {
		const s = stages[name];
		if (!s) continue;
		if (s.moved) { moved++; continue; }
		traced++;
		counts.set(s.stage, (counts.get(s.stage) ?? 0) + 1);
	}
	if (!traced && !moved) return "-";
	const list = [...counts].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).map(([k, n]) => `${k} ${n}`).join(", ");
	return `${list || "none usable"} (${traced} of ${names.length} scenes traced${moved ? `; ${moved} trace moved the physics` : ""})`;
}

export function readStages(file) {
	if (!file || !fs.existsSync(file)) return null;
	return JSON.parse(fs.readFileSync(file, "utf8"));
}

export function clustersMarkdown({ file, board, clusters, metrics, top = 40, stages = null, ledger = "" }) {
	const lines = [];
	lines.push(`# Clusters by first departure`, "");
	lines.push(`Board \`${file.replace(/\\/g, "/")}\` (${board.solver ?? "?"} solver, r-engine build ${typeof board.build === "string" ? board.build.slice(0, 12) : "?"}).`);
	lines.push(`Made by \`node tools/physics/clusters.mjs\`. V = value cluster (same frame, component and wrong amount across`);
	lines.push(`scenes), S = shape cluster (frame class x component x size). Sizes: ulps are float32 ulps at the value's`);
	lines.push(`magnitude; d is r-engine minus the nearest Studio take. Lane: the lane owning most rows (L1 = peak < 1e-3).`);
	lines.push(stages
		? `Stage: the first solver stage where r-engine's solve leaves Studio's, by \`solve-diff.mjs --record\` on the cluster's scenes with a Studio solver trace (${Object.keys(stages).length} scenes recorded). "row set": the island's bodies, constraints or rows differ; "missing in r-engine" / "missing in Studio": a solve on one side only.`
		: `Stage: from \`solve-diff.mjs --record\` where a Studio solver trace exists (no stages file).`, "");
	lines.push(`## Metrics`, "");
	const s = metrics.status;
	lines.push(`- Rows ${metrics.rows}: ${Object.entries(s).map(([k, v]) => `${v} ${k}`).join(", ")}.`);
	lines.push(`- Exact plus within-spread: **${metrics.exactOrWithin}** (exact ${s.exact ?? 0}).`);
	lines.push(`- Near rows (diverged, peak position < 1e-3): **${metrics.near}**.`);
	lines.push(`- Diverged rows departing after frame 10: **${metrics.departAfter10}**.`);
	lines.push(metrics.closed
		? `- Closed since the previous board: **${metrics.closed.total}** (${metrics.closed.byLane.map(([l, n]) => `${l} ${n}`).join(", ") || "none"}); lost: ${metrics.closed.lost.length}.`
		: `- Closed since the previous board: no previous board given (\`--previous\`).`);
	lines.push("", "| Domain group | Rows | Exact |", "|---|---:|---:|");
	for (const g of metrics.byGroup) lines.push(`| ${g.group} | ${g.rows} | ${g.exact} |`);
	if (ledger) lines.push("", ledger.trimEnd());
	const covered = clusters.slice(0, top).reduce((n, c) => n + c.rows.length, 0);
	lines.push("", `## Top ${Math.min(top, clusters.length)} of ${clusters.length} clusters (${covered} of ${clusters.reduce((n, c) => n + c.rows.length, 0)} diverged rows)`, "");
	lines.push("| # | Rows | Signature | Bodies | Example scenes | Lane | Domain groups | Stage |", "|---|---:|---|---|---|---|---|---|");
	for (const c of clusters.slice(0, top)) {
		const examples = c.rows.slice().sort((a, b) => (a.peak ?? Infinity) - (b.peak ?? Infinity)).slice(0, 3)
			.map(e => `${e.name}${e.departure?.delta != null ? ` (${fmt(e.departure.rEngine)} vs ${fmt(e.departure.studio)})` : ""}`);
		const lane = `${c.lanes[0][0]} ${c.lanes[0][1]}/${c.rows.length}`;
		const groups = c.groups.slice(0, 3).map(([g, n]) => `${g} ${n}`).join(", ");
		const bodies = c.bodies.slice(0, 3).map(([b, n]) => `${b} ${n}`).join(", ");
		lines.push(`| ${c.id} | ${c.rows.length} | ${cell(c.signature)} | ${cell(bodies)} | ${cell(examples.join("; "))} | ${cell(lane)} | ${cell(groups)} | ${cell(stageCell(c, stages))} |`);
	}
	return lines.join("\n") + "\n";
}

function parseArgs(argv) {
	const opts = { top: 40, solver: "nextgen" };
	const rest = [];
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === "--md" || a === "--json" || a === "--top" || a === "--previous" || a === "--solver" || a === "--stages" || a === "--train") opts[a.slice(2)] = argv[++i];
		else if (a === "--no-ledger") opts.ledger = false;
		else if (a === "--help" || a === "-h") opts.help = true;
		else rest.push(a);
	}
	opts.top = Number(opts.top);
	opts.board = rest[0];
	return opts;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const opts = parseArgs(process.argv.slice(2));
	if (opts.help || !opts.board) {
		console.log("usage: node tools/physics/clusters.mjs <scoreboard.json | board folder> [--md <file>] [--json <file>] [--top <n>] [--previous <board>] [--solver nextgen|legacy] [--stages <stages.json>] [--train <merge-train home>] [--no-ledger]");
		console.log("With --json, CLUSTERS.md also gets the rows closed per lane (lane-ledger.mjs) over the clusters-*.json published beside it.");
		process.exit(opts.help ? 0 : 2);
	}
	const { file, board } = readBoard(opts.board, opts.solver);
	const previous = opts.previous ? readBoard(opts.previous, opts.solver).board.rows : null;
	const { clusters, entries } = clusterBoard(board.rows);
	const metrics = boardMetrics(board.rows, previous);
	const stages = readStages(opts.stages ? path.resolve(opts.stages) : opts.md ? path.join(path.dirname(path.resolve(opts.md)), "stages.json") : null);
	if (opts.json) fs.writeFileSync(opts.json, JSON.stringify({ board: file, metrics, clusters: clusters.map(({ rows, ...c }) => ({ ...c, stage: stageCell({ rows }, stages), rows: rows.map(e => ({ ...e, ...(stages?.[e.name] ? { stage: stages[e.name].stage } : {}) })) })), unclustered: entries.length - clusters.reduce((n, c) => n + c.rows.length, 0) }, null, 1));
	// Rows closed per lane over the boards published beside --json (the train's results folder, this one included).
	// Loaded here, so a clusters.mjs copied out alone (the train's fallback) still writes the rest of CLUSTERS.md.
	let ledger = "";
	if (opts.json && opts.ledger !== false) {
		try {
			const { ledger: laneLedger, ledgerMarkdown, trainHome } = await import("./lane-ledger.mjs");
			const dir = path.dirname(path.resolve(opts.json));
			ledger = ledgerMarkdown(laneLedger(dir, trainHome(dir, opts.train), { boardMetrics, readBoard }), { exactOrWithin: metrics.exactOrWithin });
		} catch (e) {
			console.error(`clusters: no rows-closed-per-lane table: ${e.message}`);
		}
	}
	const md = clustersMarkdown({ file, board, clusters, metrics, top: opts.top, stages, ledger });
	if (opts.md) fs.writeFileSync(opts.md, md);
	else process.stdout.write(md);
	if (opts.md) console.log(`clusters: ${clusters.length} clusters over ${entries.length} diverged rows -> ${opts.md}`);
}
