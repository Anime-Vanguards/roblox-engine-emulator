#!/usr/bin/env node
// ree's parity data for the parity page (README.md here), from what CI's parity tests wrote with REE_PARITY_RECORDS
// set: probes-client.json, probes-server.json and probes-loopback.json (tests/parity.rs) and the physics scoreboards
// in physics/ (tests/physics.rs: tools/physics/run.mjs --ci --out).
//
//   node tools/parity-page/collect.mjs --records <dir> --out <parity.json> [--results <results.json>]
//     [--repo <owner/name>] [--commit <sha>]
//
// --results writes each probe's results (its expected lines and the ones ree printed differently, which the probe
// records carry) for build.mjs's results pages. --repo and --commit default to CI's GITHUB_REPOSITORY and GITHUB_SHA.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const PARITY = 'tools/parity';
const PHYSICS = 'tools/physics';

const read = (file) => JSON.parse(readFileSync(file, 'utf8'));
const text = (rel) => readFileSync(join(ROOT, rel), 'utf8');

// The Studio versions (major.minor) the expected files of a set were captured on, from their `# engine:` headers
function versions(files) {
	const found = new Set();
	for (const rel of files) {
		const match = /^# engine: Roblox Studio (\d+\.\d+)\./m.exec(text(rel));
		if (match) found.add(match[1]);
	}
	return [...found].sort();
}

// Probes that draw through rur's layout host: plain ree cannot print their lines, so CI cannot score them
function rendered(rel) {
	return /^-- parity:.*\brendered\b/m.test(text(rel));
}

export function probeGroup(set, name, rows) {
	const probes = set === 'loopback' ? `${PARITY}/probes/loopback` : `${PARITY}/probes`;
	const expected = set === 'client' ? `${PARITY}/expected` : `${PARITY}/expected/${set}`;
	const scored = rows.filter((row) => !rendered(`${probes}/${row.name}.luau`));
	const path = (row) => `${probes}/${row.name}.luau`;
	const failing = scored.filter((row) => row.missing > 0).map((row) => ({
		name: row.name,
		path: path(row),
		// (the page draws the probe's share of matching results as a small bar)
		match: row.total - row.missing,
		total: row.total,
	}));
	const passing = scored.filter((row) => row.missing === 0).map((row) => ({ name: row.name, path: path(row) }));
	// (each probe's lines and the ones ree printed differently, when its record carries them)
	const results = Object.create(null);
	for (const row of scored.filter((r) => Array.isArray(r.lines))) {
		if (row.lines.length !== row.total || row.differ?.length !== row.missing) throw new Error(`collect: the ${set} record of ${row.name} counts ${row.missing} / ${row.total} but lists ${row.differ?.length} / ${row.lines.length}`);
		results[row.name] = { lines: row.lines, differ: row.differ };
	}
	return {
		group: { name, total: scored.length, match: passing.length, failing, passing },
		results,
		files: scored.map((row) => `${expected}/${row.name}.txt`),
	};
}

export function collect(records, { repo, commit, measured = new Date().toISOString() }) {
	const version = /^version\s*=\s*"([^"]+)"/m.exec(text('Cargo.toml'))?.[1] ?? null;
	const categories = [];

	const sets = [['client', 'Client'], ['server', 'Server'], ['loopback', 'Client and server']];
	const groups = [], files = [], scripts = {};
	for (const [set, name] of sets) {
		const file = join(records, `probes-${set}.json`);
		if (!existsSync(file)) throw new Error(`collect: no ${file}: run tests/parity.rs with REE_PARITY_RECORDS set`);
		const made = probeGroup(set, name, read(file));
		groups.push(made.group);
		files.push(...made.files);
		if (Object.keys(made.results).length) scripts[name] = made.results;
	}
	categories.push({
		id: 'scripts',
		name: 'Script API',
		match: 'A probe matches when all its printed results equal Roblox\'s.',
		roblox: `Roblox Studio ${versions(files).join(' and ')}`,
		groups,
	});

	// tools/physics/run.mjs --ci --out physics/ writes physics/scoreboard.json while ree has Roblox's default (legacy)
	// solver alone, and physics/legacy/ and physics/nextgen/ once CI scores both. Each solver is its own category, never
	// mixed, and the Next Generation one appears only when CI scored it.
	categories.push(...physicsCategories(join(records, 'physics')));

	// (the results file goes with this commit's data alone: build.mjs refuses any other)
	const data = { schema: 1, engine: 'ree', repo, commit, version, measured, categories };
	return { data, results: { schema: 1, engine: 'ree', commit, categories: Object.keys(scripts).length ? { scripts } : {} } };
}

const SOLVERS = {
	legacy: { id: 'physics', name: 'Physics', roblox: 'default solver' },
	nextgen: { id: 'physics-nextgen', name: 'Physics, new solver', roblox: 'Next Generation solver' },
};

// The physics categories from run.mjs --ci --out <dir>. With one solver, <dir>/scoreboard.json is that solver's board.
// With both, <dir>/legacy/ and <dir>/nextgen/ hold each solver's board, and <dir>/scoreboard.json is only the paired
// summary (no rows' references, no solver field), which is never read as a solver's board.
export function physicsCategories(dir) {
	const board = (...parts) => join(dir, ...parts, 'scoreboard.json');
	const paired = ['legacy', 'nextgen'].filter((solver) => existsSync(board(solver)));
	if (paired.length === 1) throw new Error(`collect: ${dir} has a ${paired[0]} scoreboard without the other solver's`);
	if (paired.length === 2) return paired.map((solver) => physicsCategory(read(board(solver)), solver));
	if (!existsSync(board())) throw new Error(`collect: no physics scoreboard in ${dir}: run tests/physics.rs with REE_PARITY_RECORDS set`);
	return [physicsCategory(read(board()), 'legacy')];
}

export function physicsCategory(report, solver) {
	if (report.solver !== solver) throw new Error(`collect: the ${solver} scoreboard scores the ${report.solver} solver`);
	const byGroup = new Map();
	for (const row of report.rows) {
		// (only scenarios whose Roblox takes are in the repository: the others cannot be scored on a CI runner)
		if (row.reference?.storage !== 'repository' || row.reference?.coverage !== 'full') continue;
		// (an outcome this page does not know might be a match or a miss: refuse it rather than guess)
		if (!['exact', 'within-spread', 'diverged', 'error'].includes(row.status)) throw new Error(`collect: ${row.name} has the unknown ${solver} outcome ${row.status}`);
		const group = row.name.split('/')[0];
		if (!byGroup.has(group)) byGroup.set(group, { name: group, total: 0, match: 0, failing: [], passing: [] });
		const g = byGroup.get(group);
		g.total++;
		const scenario = { name: row.name.split('/').slice(1).join('/') || row.name, path: `${PHYSICS}/scenarios/${row.name}.luau` };
		if (row.timeCoverage !== 'partial' && (row.status === 'exact' || row.status === 'within-spread')) { g.match++; g.passing.push(scenario); }
		else g.failing.push({ ...scenario, ...physicsMiss(row) });
	}
	if (byGroup.size === 0) throw new Error(`collect: the ${solver} scoreboard has no scenario with its Roblox takes in the repository`);
	const { id, name, roblox } = SOLVERS[solver];
	return {
		id,
		name,
		match: 'A scenario matches when every frame stays within Roblox\'s own run-to-run spread.',
		roblox: `Roblox Studio ${report.studio.split('.').slice(0, 2).join('.')}, ${roblox}`,
		// (the groups with most matching first, then by name)
		groups: [...byGroup.values()].sort((a, b) => b.match / b.total - a.match / a.total || a.name.localeCompare(b.name)),
	};
}

// How far a scenario that misses gets, for its small bar on the page: the frames before its first divergence, or the
// frames its run shared with Roblox's when it matched over a partial run. A scenario with neither (an error) gets a
// one-word note. The full detail stays in the scoreboard CI writes.
export function physicsMiss(row) {
	const frames = Number.isInteger(row.frames) && row.frames > 0 ? row.frames : null;
	if (row.status === 'error') return { note: 'error' };
	if (frames && Number.isInteger(row.first?.frame) && row.first.frame >= 0) return { match: Math.min(row.first.frame, frames - 1), total: frames, unit: 'frames' };
	const shared = Object.values(row.sides ?? {}).map((side) => side.alignment).filter((a) => a?.coverage === 'partial' && Number.isInteger(a.lastGridFrame) && Number.isInteger(a.requestedFrames));
	if (shared.length) {
		const total = Math.max(...shared.map((a) => a.requestedFrames));
		const match = Math.min(...shared.map((a) => a.lastGridFrame));
		if (total > 0 && match >= 0 && match < total) return { match, total, unit: 'frames' };
	}
	return { note: row.timeCoverage === 'partial' ? 'partial run' : row.status };
}

function main(argv) {
	const opts = { repo: process.env.GITHUB_REPOSITORY, commit: process.env.GITHUB_SHA };
	for (let i = 0; i < argv.length; i += 2) opts[argv[i].replace(/^--/, '')] = argv[i + 1];
	if (!opts.records || !opts.out || !opts.repo || !opts.commit) throw new Error('usage: collect.mjs --records <dir> --out <parity.json> [--results <results.json>] [--repo <owner/name>] [--commit <sha>]');
	const { data, results } = collect(opts.records, opts);
	writeFileSync(opts.out, `${JSON.stringify(data, null, '\t')}\n`);
	// (compact: the probes' lines are most of a run's output)
	if (opts.results) writeFileSync(opts.results, `${JSON.stringify(results)}\n`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	try { main(process.argv.slice(2)); } catch (error) { console.error(error.message); process.exit(1); }
}
