// Not comparable: a change that lies only in birth-phase groups the two boards did not align alike (another alignment
// method or coverage), or only in frames the base never scored; it is listed, with what the alike groups did, but no gate fails on it.
//
// Regressions of a candidate board against a base board of the same solver, beyond a change of class. A scene that
// stays "diverged" can still get much worse: its peak error can grow many times over, or it can leave Roblox's run
// earlier. A gate that compares only classes misses that, so these count as regressions too. The thresholds ignore
// the noise of a chaotic tail: a peak must at least double and grow by a set absolute amount.
// (rotation in degrees, as the scorer reports it: 3° is about 0.05 stud at the end of a one-stud lever)
export const regressionThresholds = { factor: 2, position: 0.05, rotation: 3 };

const passes = status => status === "exact" || status === "within-spread";

// Each regression: { name, kind, base, candidate }, kind one of
//   "lost match"         the base matched (exact or within spread over the full run) and the candidate does not;
//   "earlier divergence" both diverged and in some birth-phase group the candidate's first divergence comes earlier;
//   "peak position"      both diverged and the peak position error (studs) at least doubled and grew by 0.05 or more;
//   "peak rotation"      the same for the peak rotation error (degrees), by 3 or more;
//   "remote band"        a loopback row's remote views were within their band (remoteBand pass) and are no longer.
// Scenes in only one board, scenes either board could not score, and scenes whose source or Studio truth changed
// between the boards are not compared. Both boards must come from the same scorer: a new scorer can measure a longer
// window, so its peaks are not comparable with an older one's (the physics board compares releases only when their
// tools/physics code is the same).
//
// The divergence and peak comparisons are like for like, group by group (sameAlignment): a row whose change lies only
// in groups the two boards did not score alike (another alignment method or coverage, or a longer window for a peak)
// is listed in found.notComparable with its reason instead.
export function regressions(candidateRows, baseRows, thresholds = regressionThresholds) {
	const base = new Map((baseRows ?? []).map(row => [row.name, row]));
	const found = [], notComparable = [];
	for (const row of candidateRows ?? []) {
		const before = base.get(row.name);
		if (!before) continue;
		const truth = r => r.reference?.sha256;
		if ((before.source && row.source && before.source !== row.source) || (truth(before) && truth(row) && truth(before) !== truth(row))) continue;
		if (before.remoteBand?.status === "pass" && row.remoteBand && row.remoteBand.status !== "pass")
			found.push({ name: row.name, kind: "remote band", base: "pass", candidate: row.remoteBand.status });
		const matched = r => passes(r.status) && r.timeCoverage !== "partial";
		if (matched(before) && !matched(row)) {
			found.push({ name: row.name, kind: "lost match", base: before.status, candidate: row.error ?? row.status });
			continue;
		}
		if (before.status !== "diverged" || row.status !== "diverged") continue;
		const pairs = groupPairs(before, row);
		// Earlier divergence: the largest move among groups scored alike; the candidate's frame must lie inside what
		// the base scored, or the base never looked there.
		let moved = null;
		for (const [p, g] of pairs.filter(([p, g]) => sameAlignment(p, g))) {
			if (!Number.isInteger(p.first) || !Number.isInteger(g.first) || g.first >= p.first) continue;
			if (Number.isInteger(p.lastFrame) && g.first > p.lastFrame) continue;
			if (!moved || p.first - g.first > moved.base - moved.candidate) moved = { name: row.name, kind: "earlier divergence", base: p.first, candidate: g.first };
		}
		const a = before.first?.frame, b = row.first?.frame;
		if (moved) found.push(moved);
		else if (Number.isInteger(a) && Number.isInteger(b) && b < a) notComparable.push({ name: row.name, kind: "earlier divergence", base: a, candidate: b, reason: "alignment",
			alike: alikeGroups(pairs.filter(([p, g]) => sameAlignment(p, g)), pairs.length, ([p, g]) => p.first === g.first ? null : [p.first, g.first]) });
		// Peaks: over groups aligned by the same method where the candidate scored no more of the run than the base (a
		// peak that doubles over less time is a regression all the same).
		const peakBase = {}, peakCandidate = {};
		for (const [p, g] of pairs) {
			if (!peakComparable(p, g)) continue;
			for (const quantity of ["position", "rotation"]) {
				const x = p.max?.[quantity], y = g.max?.[quantity];
				if (Number.isFinite(x)) peakBase[quantity] = Math.max(peakBase[quantity] ?? 0, x);
				if (Number.isFinite(y)) peakCandidate[quantity] = Math.max(peakCandidate[quantity] ?? 0, y);
			}
		}
		for (const quantity of ["position", "rotation"]) {
			const rose = (p, q) => Number.isFinite(p) && Number.isFinite(q) && q >= thresholds.factor * p && q - p >= thresholds[quantity];
			const p = peakBase[quantity], q = peakCandidate[quantity];
			if (rose(p, q)) found.push({ name: row.name, kind: "peak " + quantity, base: p, candidate: q });
			else if (rose(before.max?.[quantity], row.max?.[quantity])) notComparable.push({ name: row.name, kind: "peak " + quantity, base: before.max[quantity], candidate: row.max[quantity],
				reason: pairs.some(([p, g]) => p.method !== g.method) ? "alignment" : "window",
				alike: alikeGroups(pairs.filter(([p, g]) => peakComparable(p, g)), pairs.length, ([p, g]) => {
					const x = p.max?.[quantity], y = g.max?.[quantity];
					return x === y || (Number.isFinite(x) && Number.isFinite(y) && Math.abs(y - x) <= 1e-12 * Math.max(Math.abs(x), Math.abs(y))) ? null : [x, y];
				}) });
		}
	}
	const order = (x, y) => x.name.localeCompare(y.name, "en") || x.kind.localeCompare(y.kind, "en");
	found.sort(order);
	found.notComparable = notComparable.sort(order);
	return found;
}

// A row's result is the worst over its sides and birth-phase groups, and each group is scored on its own: its
// alignment method ("matching measured physics steps", "measured physics time", ...), its coverage and the span of
// the run it scored (alignment.commonSeconds, through lastGridFrame). The same scorer can align one group two ways on
// two builds (one build's steps match Roblox's, the other's do not), and the row's own alignment describes only its
// first group. So the boards are compared group by group (side, world phase, ticks, schedule; one schedule can hold
// several phases). Rows without groups compare as one group per side.
function groupsOf(row) {
	const out = new Map();
	const entry = (result, fallback) => ({ method: result?.alignment?.method ?? null, coverage: result?.alignment?.coverage ?? fallback?.timeCoverage ?? null,
		seconds: result?.alignment?.commonSeconds, lastFrame: result?.alignment?.lastGridFrame, first: result?.first?.frame ?? null, max: result?.max ?? fallback?.max });
	for (const [side, data] of Object.entries(row.sides ?? {})) {
		const groups = data?.birthPhase?.groups?.filter(g => g.result) ?? [];
		if (groups.length) for (const g of groups) out.set(`${side} ${g.worldPhase} ${g.ticks} ${g.scheduleKey ?? ""}`, entry(g.result));
		else out.set(side, entry(data, row));
	}
	if (!out.size) out.set("row", entry({ first: row.first, max: row.max }, row));
	return out;
}

function groupPairs(before, row) {
	const a = groupsOf(before), pairs = [];
	for (const [key, g] of groupsOf(row)) if (a.has(key)) pairs.push([a.get(key), g, key]);
	return pairs;
}

// What the groups both boards scored alike did, for a change listed as not comparable: how many there are of the
// groups both rows hold, and each one whose value moved ({ group, base, candidate }), so a reviewer can see whether
// anything real hides behind "alignment" or "window".
function alikeGroups(alike, total, change) {
	const label = key => key.replace(/^(\S+) (\S+) \S+ .*$/, "$1 wp$2");
	const moved = [];
	for (const pair of alike) {
		const c = change(pair);
		if (c) moved.push({ group: label(pair[2]), base: c[0], candidate: c[1] });
	}
	return { groups: alike.length, of: total, moved };
}

// One line per not-comparable change: the change and what the groups aligned alike did.
export function notComparableLines(list) {
	return list.map(r => {
		const a = r.alike;
		const what = !a ? "" : !a.groups ? "; no group aligned alike on both boards"
			: `; ${a.groups} of ${a.of} groups aligned alike, ${a.moved.length ? "moved: " + a.moved.map(m => `${m.group} ${shown(m.base)} → ${shown(m.candidate)}${shown(m.base) === shown(m.candidate) && typeof m.base === "number" ? ` (Δ ${(m.candidate - m.base).toExponential(1)})` : ""}`).join(", ") : "unchanged"}`;
		return `${r.name}: ${r.kind} ${shown(r.base)} → ${shown(r.candidate)} (not comparable: ${r.reason})${what}`;
	});
}

// Two groups were scored alike when they used the same alignment method and reached the same coverage.
export function sameAlignment(p, g) {
	return p.method === g.method && p.coverage === g.coverage;
}

function peakComparable(p, g) {
	if (p.method !== g.method) return false;
	if (Number.isFinite(g.seconds) && Number.isFinite(p.seconds)) return g.seconds <= p.seconds + 1e-9;
	return !(p.coverage === "partial" && g.coverage !== "partial");
}

// The regressions a package explains: its file lists one scene, or "scene: kind", per line ("#" starts a comment).
// Returns each explained regression as "scene: kind".
export function explainedRegressions(found, text) {
	const lines = new Set(text.split(/\r?\n/).map(line => line.replace(/#.*/, "").trim()).filter(Boolean));
	return found.filter(r => lines.has(r.name) || lines.has(r.name + ": " + r.kind)).map(r => r.name + ": " + r.kind);
}

const shown = v => typeof v === "number" && !Number.isInteger(v) ? v.toPrecision(3) : String(v);

// One line per regression, for the console and the scoreboard's markdown.
export function regressionLines(found) {
	return found.map(r => `${r.name}: ${r.kind} ${shown(r.base)} → ${shown(r.candidate)}`);
}

// node tools/physics/regressions.mjs <base board dir or scoreboard.json> <candidate board> [--explained <file>]...
// Lists the candidate's regressions against the base. Exits 1 on any the files (one per package, so a batch passes
// each entry's) do not explain, and 2 when it cannot compare: boards from another solver, Studio pin or score version
// (a scorer change starts a new baseline), or a missing or broken file. Only 1 means the candidate regressed.
if (process.argv[1] && (await import("node:path")).resolve(process.argv[1]) === (await import("node:url")).fileURLToPath(import.meta.url)) {
	const fs = await import("node:fs"), path = await import("node:path");
	const args = process.argv.slice(2), explainedFiles = [];
	for (let at; (at = args.indexOf("--explained")) >= 0;) explainedFiles.push(args.splice(at, 2)[1]);
	let base, candidate, explainedText;
	try {
		if (args.length !== 2 || explainedFiles.some(f => !f)) throw new Error("Usage: node tools/physics/regressions.mjs <base board> <candidate board> [--explained <file>]...");
		[base, candidate] = args.map(p => JSON.parse(fs.readFileSync(fs.statSync(p).isDirectory() ? path.join(p, "scoreboard.json") : p, "utf8")));
		if ((base.solver ?? "legacy") !== (candidate.solver ?? "legacy") || base.studio !== candidate.studio || (base.scoreVersion ?? 1) !== (candidate.scoreVersion ?? 1))
			throw new Error("The boards must use the same solver, Studio pin and score version.");
		// A profile board (fluid forces, stepping, streaming, ...) scores other truth than the default board.
		if (!(await import("node:util")).isDeepStrictEqual(base.startup ?? null, candidate.startup ?? null))
			throw new Error(`The boards must use the same startup profile (${JSON.stringify(base.startup ?? null)} vs ${JSON.stringify(candidate.startup ?? null)}).`);
		explainedText = explainedFiles.map(f => fs.readFileSync(f, "utf8")).join("\n");
	} catch (error) {
		console.error(`regressions.mjs: not compared: ${error.message}`);
		process.exit(2);
	}
	const found = regressions(candidate.rows, base.rows);
	const explained = explainedRegressions(found, explainedText);
	const open = found.filter(r => !explained.includes(r.name + ": " + r.kind));
	regressionLines(found).forEach((line, j) => console.log((explained.includes(found[j].name + ": " + found[j].kind) ? "  explained: " : "  ") + line));
	const skipped = reason => new Set(found.notComparable.filter(r => r.reason === reason).map(r => r.name)).size;
	console.log(`${found.length} regressions, ${open.length} unexplained. Not comparable: ${skipped("window")} rows whose rise lies only in a longer scored window, ${skipped("alignment")} rows whose change lies only in groups aligned differently on the two boards.`);
	if (found.notComparable.length) console.log(notComparableLines(found.notComparable).map(line => "  " + line).join("\n"));
	if (open.length) process.exitCode = 1;
}
