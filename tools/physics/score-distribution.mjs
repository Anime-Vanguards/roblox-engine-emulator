import fs from "node:fs";
import path from "node:path";
import { here } from "./scenario.mjs";
import { fixtureKey } from "./board-index.mjs";

const limits = [0.001, 0.01, 0.1, 1];
const measured = new Set(["exact", "within-spread", "diverged"]);
const digits = n => Number.isFinite(n) ? String(+n.toPrecision(4)) : "—";

export function latestDiagnostic() {
	const dir = path.join(here, "diagnostics");
	try {
		const { source } = JSON.parse(fs.readFileSync(path.join(dir, "latest.json"), "utf8"));
		if (!/^[\da-f]{8,40}$/.test(source)) throw new Error("Invalid latest physics diagnostic revision");
		const report = JSON.parse(fs.readFileSync(path.join(dir, source, "scoreboard.json"), "utf8"));
		if (!report.source.startsWith(source)) throw new Error("Latest physics diagnostic revision and scoreboard disagree");
		return report;
	} catch (error) {
		if (error.code === "ENOENT") return {source:null,rows:[]};
		throw error;
	}
}

// The published measurement scopes can overlap. New scenarios use their header
// and directory until the next frozen diagnostic supplies the reviewed scopes.
function defaultPackages(row) {
	const group = row.name.split("/")[0], tags = new Set(row.tags ?? []);
	switch (group) {
		case "mesh-measured": return ["MESH-COLLISION"];
		case "characters": case "measure-humanoid": return ["HUMANOID"];
		case "events": case "filters": return ["EVENTS"];
		case "movers": return ["MOVERS"];
		case "gravity": case "assemblies": case "kinematic": case "sleep": case "core-review": return ["CORE"];
		case "drop": case "bounce": case "rolling": case "stacking": case "shapes": case "friction": case "measure-contact": return ["COLLIDE"];
		case "perf": case "perf-baseline": return ["PERF-BASELINE"];
		case "seed": return ["HARNESS"];
		case "fuzz": case "fuzz-work": return ["FUZZ"];
	}
	const matches = [
		["CONSTRAINTS-A", ["hinge","socket","ball-socket","prismatic","cylindrical","universal","articulation"]],
		["CONSTRAINTS-B", ["spring","rope","rod","torsion","plane","winch","animation-constraint"]],
		["MOVERS", ["mover","force","torque","rocket"]],
		["HUMANOID", ["humanoid","rig"]],
		["COLLIDE", ["collision","contact","impact"]],
		["EVENTS", ["touch","touched","event"]],
	].filter(([, keys]) => keys.some(key => tags.has(key))).map(([scope]) => scope);
	if (matches.length) return matches;
	if (group === "measure-constraints") return ["CONSTRAINTS-A", "CONSTRAINTS-B"];
	if (["games","vehicles","machines","chaos"].includes(group)) return ["SCENARIOS-GAMES"];
	return ["Unassigned"];
}

function measurements(row) {
	const peak = row.max?.position, first = row.first?.frame;
	return {
		peak: (row.timeCoverage ?? row.coverage) !== "partial" && measured.has(row.status) && Number.isFinite(peak) && peak >= 0 ? peak : null,
		first: row.status === "diverged" && Number.isInteger(first) && first >= 0 ? first : null,
	};
}

function median(values) {
	if (!values.length) return null;
	values.sort((a,b) => a-b);
	const mid = Math.floor(values.length / 2);
	return values.length % 2 ? values[mid] : (values[mid-1] + values[mid])/2;
}

function stats(points) {
	const peaks = points.map(p => p.peak).filter(n => n !== null);
	const frames = points.map(p => p.first).filter(n => n !== null);
	const late = frames.filter(f => f > 60).length;
	return {
		cases:points.length, measuredPeaks:peaks.length,
		under:limits.map(v => peaks.filter(n => n < v).length), medianPeak:median(peaks),
		firstDivergences:frames.length, medianFirstPH:median(frames),
		afterPH60:late, afterPH60Share:frames.length ? late/frames.length : null,
	};
}

// (row-file.mjs: a row in a board's row store carries its grid key already worked out)
const rowMeta = Symbol.for("r-engine.physics.rowMeta");

export const distributionGrid = row => grid(row);

function grid(row) {
	return Object.entries(row.roles ?? row.sides ?? {}).sort(([a],[b]) => a.localeCompare(b)).map(([role, side]) => {
		const a = side.alignment ?? side;
		const seconds = a.commonSeconds ?? a.seconds;
		const groups = (side.birthPhase?.groups ?? side.groups ?? []).map(g => [
			g.worldPhase ?? g.residue ?? null, g.ticks ?? null, g.takes ?? [],
			g.confirmed ?? (g.effective?.phaseVersion >= 2 && g.effective?.phaseSource === "override" &&
				g.effective.worldPhase === g.worldPhase && g.effective.measuredWorldPhase === g.worldPhase && g.effective.scheduleConfirmed === true),
		]);
		return [role,a.coverage ?? null,a.method ?? null,a.lastGridFrame ?? a.throughPH ?? null,
			Number.isFinite(seconds) ? Math.round(seconds*1e8) : null,groups];
	});
}

const difference = (value, prior) => value === null || prior === null ? null : value-prior;
function pairedStats(points) {
	const pairs = points.filter(p => p.prior);
	const current = stats(pairs), previous = stats(pairs.map(p => p.prior));
	const delta = {};
	for (const key of ["measuredPeaks","medianPeak","firstDivergences","medianFirstPH","afterPH60","afterPH60Share"])
		delta[key] = pairs.length ? difference(current[key],previous[key]) : null;
	delta.under = current.under.map((n,i) => pairs.length ? n-previous.under[i] : null);
	return { matchedCases:pairs.length, current, previous, delta };
}

export function scoreDistributions(rows, reference, {fromV2=false} = {}) {
	const baseline = new Map((reference.rows ?? []).map(r => [r.name,r]));
	const groups = new Map(), worst = [];
	function add(kind, name, point) {
		const key = kind+"/"+name;
		if (!groups.has(key)) groups.set(key,{kind,name,points:[]});
		groups.get(key).points.push(point);
	}
	for (const row of rows) {
		const old = baseline.get(row.name);
		const originalScopes = row.packages ?? old?.packages;
		const scopes = originalScopes?.length ? originalScopes : defaultPackages(row);
		const cohort = row.cohort ?? old?.cohort ?? (row.name.startsWith("fuzz-work/") ? "FUZZ originals" : row.name.startsWith("mesh-measured/") ? "mounted mesh" : "published");
		const point = measurements(row);
		if (fromV2) {
			const d = row.fromV2;
			if (d?.sameGrid) point.prior = measurements({timeCoverage:row.timeCoverage ?? row.coverage,status:d.prior,max:{position:d.priorPeak},first:{frame:d.priorFirstPH}});
		} else if (old && row.source && row.fixture && row.source === old.source &&
			fixtureKey(row) === fixtureKey(old) && (row[rowMeta]?.grid ?? JSON.stringify(grid(row))) === JSON.stringify(grid(old))) {
			point.prior = measurements(old);
		}
		add("total","All scenarios",point);
		add("corpus",cohort,point);
		for (const scope of scopes) add("package",scope,point);
		if (point.peak !== null) worst.push({name:row.name,peak:point.peak,packages:scopes,coverage:row.timeCoverage ?? row.coverage ?? null});
	}
	const summaries = [...groups.values()].map(({kind,name,points}) => ({kind,name,...stats(points),comparison:pairedStats(points)}));
	const order = ["total","corpus","package"];
	summaries.sort((a,b) => order.indexOf(a.kind)-order.indexOf(b.kind) || a.name.localeCompare(b.name,"en"));
	worst.sort((a,b) => b.peak-a.peak || a.name.localeCompare(b.name,"en"));
	return {limits,previousSource:fromV2 ? reference.previousSource : reference.source,groups:summaries,largest:worst.slice(0,10)};
}

export function distributionMarkdown(distribution) {
	const label = (name,kind) => kind === "corpus" ? "Corpus · "+name : name;
	const value = (n,delta,percent=false) => {
		const scale = percent ? 100 : 1;
		const base = n === null ? "—" : digits(n*scale)+(percent ? "%" : "");
		return delta === null ? base : base+" ("+(delta>0 ? "+" : "")+digits(delta*scale)+(percent ? " pp" : "")+")";
	};
	const comparison = distribution.previousSource ? "Parentheses show changes against "+distribution.previousSource.slice(0,8)+" on identical sources, references and measured time grids." : "This checkout has no prior diagnostic for comparison.";
	const out = ["## Error distribution","",
		"Peak position counts are cumulative and use strict cutoffs in studs. The PH median and late share use cases with a measured first divergence. Peak statistics exclude partial time comparisons. "+comparison+" Package scopes can overlap.","",
		"| Corpus or package | Measured peaks | <0.001 | <0.01 | <0.1 | <1 | Median peak (studs) | First PH measured | Median first PH | First after PH60 | Paired cases |",
		"| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"];
	for (const row of distribution.groups) {
		const d = row.comparison.delta;
		const cols = [label(row.name,row.kind),value(row.measuredPeaks,d.measuredPeaks),...row.under.map((n,i)=>value(n,d.under[i])),
			value(row.medianPeak,d.medianPeak),value(row.firstDivergences,d.firstDivergences),value(row.medianFirstPH,d.medianFirstPH),
			value(row.afterPH60Share,d.afterPH60Share,true),row.comparison.matchedCases];
		out.push("| "+cols.join(" | ")+" |");
	}
	const biggest = distribution.largest.map(r => "\x60"+r.name+"\x60 ("+r.packages.join(" / ")+", "+digits(r.peak)+" studs)");
	out.push("",biggest.length ? "**Largest observed position errors**  "+biggest.join(" · ")+"." : "No case supplied a measured position error.","");
	return out;
}
