// Regressions of a candidate board against a base board of the same solver, beyond a change of class. A scene that
// stays "diverged" can still get much worse: its peak error can grow many times over, or it can leave Roblox's run
// earlier. A gate that compares only classes misses that, so these count as regressions too. The thresholds ignore
// the noise of a chaotic tail: a peak must at least double and grow by a set absolute amount.
// (rotation in degrees, as the scorer reports it: 3° is about 0.05 stud at the end of a one-stud lever)
export const regressionThresholds = { factor: 2, position: 0.05, rotation: 3 };

const passes = status => status === "exact" || status === "within-spread";

// Each regression: { name, kind, base, candidate }, kind one of
//   "lost match"         the base matched (exact or within spread over the full run) and the candidate does not;
//   "earlier divergence" both diverged and the candidate's first divergence comes at an earlier frame;
//   "peak position"      both diverged and the peak position error (studs) at least doubled and grew by 0.05 or more;
//   "peak rotation"      the same for the peak rotation error (degrees), by 3 or more.
// Scenes in only one board, scenes either board could not score, and scenes whose source or Studio truth changed
// between the boards are not compared. Both boards must come from the same scorer: a new scorer can measure a longer
// window, so its peaks are not comparable with an older one's (the physics board compares releases only when their
// tools/physics code is the same). Peaks are compared only over spans both boards scored (comparablePeaks); a row whose
// whole peak rise lies in frames the base never scored is listed in found.notComparable instead.
export function regressions(candidateRows, baseRows, thresholds = regressionThresholds) {
	const base = new Map((baseRows ?? []).map(row => [row.name, row]));
	const found = [], notComparable = [];
	for (const row of candidateRows ?? []) {
		const before = base.get(row.name);
		if (!before) continue;
		const truth = r => r.reference?.sha256;
		if ((before.source && row.source && before.source !== row.source) || (truth(before) && truth(row) && truth(before) !== truth(row))) continue;
		const matched = r => passes(r.status) && r.timeCoverage !== "partial";
		if (matched(before) && !matched(row)) {
			found.push({ name: row.name, kind: "lost match", base: before.status, candidate: row.error ?? row.status });
			continue;
		}
		if (before.status !== "diverged" || row.status !== "diverged") continue;
		const a = before.first?.frame, b = row.first?.frame;
		if (Number.isInteger(a) && Number.isInteger(b) && b < a) found.push({ name: row.name, kind: "earlier divergence", base: a, candidate: b });
		const shared = comparablePeaks(before, row);
		for (const quantity of ["position", "rotation"]) {
			const rose = (p, q) => Number.isFinite(p) && Number.isFinite(q) && q >= thresholds.factor * p && q - p >= thresholds[quantity];
			const p = shared.base[quantity], q = shared.candidate[quantity];
			if (rose(p, q)) found.push({ name: row.name, kind: "peak " + quantity, base: p, candidate: q });
			else if (rose(before.max?.[quantity], row.max?.[quantity])) notComparable.push({ name: row.name, kind: "peak " + quantity, base: before.max[quantity], candidate: row.max[quantity] });
		}
	}
	const order = (x, y) => x.name.localeCompare(y.name, "en") || x.kind.localeCompare(y.kind, "en");
	found.sort(order);
	found.notComparable = notComparable.sort(order);
	return found;
}

// A row's peak is the largest over its sides and birth-phase groups, and each group scores its own span of the run:
// two rows can both be "partial" and still score different spans (a clock step one build marks unknown ends that
// build's window early), and the row's own alignment describes only its first group. So peaks are compared group by
// group: over the groups (side, world phase, ticks, schedule; one schedule can hold several phases) present in both
// rows where the candidate scored no more of the run than the base (alignment.commonSeconds), the largest base peak
// against the largest candidate peak. A candidate peak that doubles over less time is a regression all the same.
// Rows without groups compare as one group each.
function peakGroups(row) {
	const out = new Map();
	for (const [side, data] of Object.entries(row.sides ?? {})) {
		const groups = data?.birthPhase?.groups?.filter(g => g.result) ?? [];
		if (groups.length) for (const g of groups) out.set(`${side} ${g.worldPhase} ${g.ticks} ${g.scheduleKey ?? ""}`, { seconds: g.result.alignment?.commonSeconds, max: g.result.max });
		else out.set(side, { seconds: data?.alignment?.commonSeconds, max: data?.max ?? row.max });
	}
	if (!out.size) out.set("row", { seconds: null, max: row.max, coverage: row.timeCoverage });
	return out;
}

export function comparablePeaks(before, row) {
	const a = peakGroups(before), b = peakGroups(row);
	const base = {}, candidate = {};
	for (const [key, g] of b) {
		const p = a.get(key);
		if (!p) continue;
		const comparable = Number.isFinite(g.seconds) && Number.isFinite(p.seconds) ? g.seconds <= p.seconds + 1e-9 : !(before.timeCoverage === "partial" && row.timeCoverage !== "partial");
		if (!comparable) continue;
		for (const quantity of ["position", "rotation"]) {
			const x = p.max?.[quantity], y = g.max?.[quantity];
			if (Number.isFinite(x)) base[quantity] = Math.max(base[quantity] ?? 0, x);
			if (Number.isFinite(y)) candidate[quantity] = Math.max(candidate[quantity] ?? 0, y);
		}
	}
	return { base, candidate };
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

// node tools/physics/regressions.mjs <base board dir or scoreboard.json> <candidate board> [--explained <file>]
// Lists the candidate's regressions against the base and exits 1 on any its file does not explain.
if (process.argv[1] && (await import("node:path")).resolve(process.argv[1]) === (await import("node:url")).fileURLToPath(import.meta.url)) {
	const fs = await import("node:fs"), path = await import("node:path");
	const args = process.argv.slice(2), at = args.indexOf("--explained");
	const explainedFile = at < 0 ? null : args.splice(at, 2)[1];
	if (args.length !== 2) throw new Error("Usage: node tools/physics/regressions.mjs <base board> <candidate board> [--explained <file>]");
	const [base, candidate] = args.map(p => JSON.parse(fs.readFileSync(fs.statSync(p).isDirectory() ? path.join(p, "scoreboard.json") : p, "utf8")));
	if ((base.solver ?? "legacy") !== (candidate.solver ?? "legacy") || base.studio !== candidate.studio || (base.scoreVersion ?? 1) !== (candidate.scoreVersion ?? 1))
		throw new Error("The boards must use the same solver, Studio pin and score version.");
	const found = regressions(candidate.rows, base.rows);
	const explained = explainedFile ? explainedRegressions(found, fs.readFileSync(explainedFile, "utf8")) : [];
	const open = found.filter(r => !explained.includes(r.name + ": " + r.kind));
	regressionLines(found).forEach((line, j) => console.log((explained.includes(found[j].name + ": " + found[j].kind) ? "  explained: " : "  ") + line));
	console.log(`${found.length} regressions, ${open.length} unexplained. ${new Set(found.notComparable.map(r => r.name)).size} more rows rose past the thresholds over a longer scored window than the base's (not comparable).`);
	if (open.length) process.exitCode = 1;
}
