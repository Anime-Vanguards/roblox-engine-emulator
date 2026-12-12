#!/usr/bin/env node
// r-engine's parity data for the parity page (README.md here), from what CI's parity tests wrote with R_ENGINE_PARITY_RECORDS
// set: probes-client.json, probes-server.json and probes-loopback.json (tests/parity.rs) and the physics scoreboards
// in physics/ (tests/physics.rs: tools/physics/run.mjs --ci --out). The probes' records make Script API and Networking.
//
//   node tools/parity-page/collect.mjs --records <dir> --out <parity.json> [--results <results.json>]
//     [--repo <owner/name>] [--commit <sha>]
//
// --results writes each probe's results (its expected lines and the ones r-engine printed differently, which the probe
// records carry) for build.mjs's results pages. --repo and --commit default to CI's GITHUB_REPOSITORY and GITHUB_SHA.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { coverageMatrix, profileBoards, readReflection, readScenes } from '../physics/coverage-matrix.mjs';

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

// Probes that draw through r-interface's layout host: plain r-engine cannot print their lines, so CI cannot score them
function rendered(rel) {
	return /^-- parity:.*\brendered\b/m.test(text(rel));
}

const probesDir = (set) => set === 'loopback' ? `${PARITY}/probes/loopback` : `${PARITY}/probes`;
const expectedDir = (set) => set === 'client' ? `${PARITY}/expected` : `${PARITY}/expected/${set}`;

export function probeGroup(set, name, rows) {
	const probes = probesDir(set);
	const expected = expectedDir(set);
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
	// (each probe's lines and the ones r-engine printed differently, when its record carries them)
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
	const groups = [], files = [], scripts = {}, rows = {};
	for (const [set, name] of sets) {
		const file = join(records, `probes-${set}.json`);
		if (!existsSync(file)) throw new Error(`collect: no ${file}: run tests/parity.rs with R_ENGINE_PARITY_RECORDS set`);
		rows[set] = read(file);
		const made = probeGroup(set, name, rows[set]);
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
	const networking = networkingCategory(rows);
	categories.push(networking.category);

	// tools/physics/run.mjs --ci --out physics/ writes physics/scoreboard.json while r-engine has Roblox's default (legacy)
	// solver alone, and physics/legacy/ and physics/nextgen/ once CI scores both. Each solver is its own category, never
	// mixed, and the Next Generation one appears only when CI scored it.
	categories.push(...physicsCategories(join(records, 'physics')));

	// (the results file goes with this commit's data alone: build.mjs refuses any other)
	const data = { schema: 1, engine: 'r-engine', repo, commit, version, measured, categories };
	const results = {};
	if (Object.keys(scripts).length) results.scripts = scripts;
	if (Object.keys(networking.results).length) results.networking = networking.results;
	return { data, results: { schema: 1, engine: 'r-engine', commit, categories: results } };
}

// The Networking category: the probes whose results are what crosses between a server and its clients (a remote's values,
// calls and order, what replicates and when, the clocks the two sides share) or how a value is packed to cross (JSON,
// EncodingService's buffers, the buffer library, attributes). They are listed here by group, never picked by name at run
// time, so the set changes only by an edit someone reviews; collect.test.mjs fails when a remote_*, replicat* or clients_*
// probe is left out. A name is the probe's path under tools/parity/probes without `.luau`.
//
// Left out on purpose: encoding_hash (a hash carries nothing across), table_breadth, table_depth and table_keys (copies inside
// one process: Bindables, JSONEncode, the stores; remote_breadth, remote_depth and remote_keys are their remote cases), and
// the paired probes of what a server builds or decides for a player (character_*, team_*, player_*, query_collision_groups).
//
// These probes also stay in Script API: that category is every probe, and this one shows part of it on its own. The page
// adds no categories together, so no figure counts a probe twice. In this category a probe is one case: a probes/ probe's
// client and server runs together (its results the client's lines, then the server's, each named by its side), a paired
// probe's one session (its lines name their side already).
export const NETWORKING = [
	{ name: 'Remote arguments', probes: [
		'loopback/remote_values', 'loopback/remote_datatypes', 'loopback/remote_tables', 'loopback/remote_keys',
		'loopback/remote_depth', 'loopback/remote_nesting', 'loopback/remote_breadth', 'loopback/remote_instance_handles',
		'loopback/remote_limits', 'loopback/buffer_sizes', 'loopback/cframe_wire', 'loopback/user_remotes',
	] },
	{ name: 'Remote calls and timing', probes: [
		'remote_call_order', 'loopback/remote_call_order', 'loopback/remote_wrong_side', 'loopback/remote_missing',
		'loopback/remote_function', 'loopback/remote_callback_errors', 'loopback/remote_callback_threads',
		'loopback/remote_queue', 'loopback/remote_unreliable', 'loopback/remote_return_order', 'loopback/remote_phase',
		'loopback/remote_time', 'loopback/remote_latency', 'loopback/clients_relay', 'loopback/clients_leave',
		'loopback/own_kick', 'loopback/client_kick',
		'loopback/server_time', 'loopback/distributed_game_time', 'loopback/long_frame_clocks',
	] },
	{ name: 'Replication', probes: [
		'loopback/replicated_properties', 'loopback/replicated_values', 'loopback/replicated_attributes',
		'loopback/replicated_services', 'loopback/replication_order', 'loopback/replication_batching',
		'loopback/replication_hierarchy', 'loopback/replication_same_frame_moves', 'loopback/replication_reentry_tree',
		'loopback/replication_client_moved', 'loopback/replicated_model_moves', 'loopback/seat_replication',
		'loopback/child_order', 'loopback/constrained_values', 'loopback/starting_replicators', 'loopback/clients_join',
		'loopback/clients_join_lists', 'loopback/clients_order', 'loopback/clients_private', 'loopback/clients_same_frame',
		'loopback/clients_wire', 'loopback/humanoid_replication', 'loopback/animation_replication',
		'loopback/animation_replication_owner', 'loopback/sound_replication', 'loopback/style_replication',
		'loopback/collision_groups', 'loopback/world_model_groups', 'replicated_write_price', 'replicated_dearer_price',
	] },
	{ name: 'Encoding', probes: [
		'json', 'json_more', 'json_numbers', 'json_limits', 'encoding', 'buffer_vector_f32', 'buffer_vector_time',
		'instance_attributes',
	] },
];

// The Networking category and its probes' results (by group, then probe, when the records carry lines) from the three
// sets' records ({ client, server, loopback }: tests/parity.rs's rows). A listed probe with no record fails, as does one
// listed twice or one CI cannot score (rendered), rather than shrink the count.
export function networkingCategory(rows) {
	const bySet = Object.fromEntries(Object.entries(rows).map(([set, list]) => [set, new Map(list.map((row) => [row.name, row]))]));
	const seen = new Set(), files = [], results = Object.create(null);
	const groups = NETWORKING.map(({ name, probes }) => {
		const group = { name, total: 0, match: 0, failing: [], passing: [] };
		for (const probe of probes) {
			if (seen.has(probe)) throw new Error(`collect: ${probe} is listed twice in Networking`);
			seen.add(probe);
			const paired = probe.startsWith('loopback/');
			const base = paired ? probe.slice('loopback/'.length) : probe;
			const path = `${PARITY}/probes/${probe}.luau`;
			if (rendered(path)) throw new Error(`collect: the Networking probe ${probe} draws through r-interface, which CI cannot score`);
			const runs = (paired ? ['loopback'] : ['client', 'server']).map((set) => [set, bySet[set]?.get(base)]).filter(([, row]) => row);
			if (runs.length === 0) throw new Error(`collect: the Networking probe ${probe} has no record: renamed, removed or not captured?`);
			group.total++;
			// (a probe that differs is drawn as the share of its results that match, a client's and a server's run together)
			const total = runs.reduce((sum, [, row]) => sum + row.total, 0);
			const missing = runs.reduce((sum, [, row]) => sum + row.missing, 0);
			if (missing === 0) {
				group.match++;
				group.passing.push({ name: probe, path });
			} else group.failing.push({ name: probe, path, match: total - missing, total });
			if (runs.every(([, row]) => Array.isArray(row.lines))) {
				const lines = [], differ = [];
				for (const [set, row] of runs) {
					if (row.lines.length !== row.total || row.differ?.length !== row.missing) throw new Error(`collect: the ${set} record of ${row.name} counts ${row.missing} / ${row.total} but lists ${row.differ?.length} / ${row.lines.length}`);
					const side = (line) => (paired || line === null ? line : `${set}: ${line}`);
					for (const [index, line] of row.differ) differ.push([lines.length + index, side(line)]);
					lines.push(...row.lines.map(side));
				}
				(results[name] ??= Object.create(null))[probe] = { lines, differ };
			}
			for (const [set] of runs) files.push(`${expectedDir(set)}/${base}.txt`);
		}
		return group;
	});
	const category = {
		id: 'networking',
		name: 'Networking',
		match: 'A probe matches when all its printed results equal Roblox\'s, on each side it runs on.',
		roblox: `Roblox Studio ${versions(files).join(' and ')}`,
		groups,
	};
	return { category, results };
}

// The Next Generation solver is r-engine's target, so it is "Physics" and comes first; the ids keep the pages' URLs.
const SOLVERS = {
	nextgen: { id: 'physics-nextgen', name: 'Physics', roblox: null },
	legacy: { id: 'physics', name: 'Physics, old solver', roblox: 'default solver' },
};

// The physics categories from run.mjs --ci --out <dir>. With one solver, <dir>/scoreboard.json is that solver's board.
// With both, <dir>/legacy/ and <dir>/nextgen/ hold each solver's board, and <dir>/scoreboard.json is only the paired
// summary (no rows' references, no solver field), which is never read as a solver's board.
export function physicsCategories(dir) {
	const board = (...parts) => join(dir, ...parts, 'scoreboard.json');
	const paired = ['legacy', 'nextgen'].filter((solver) => existsSync(board(solver)));
	if (paired.length === 1) throw new Error(`collect: ${dir} has a ${paired[0]} scoreboard without the other solver's`);
	if (paired.length === 2) return Object.keys(SOLVERS).map((solver) => physicsCategory(read(board(solver)), solver, solver === 'nextgen' ? coverageInputs() : undefined));
	if (!existsSync(board())) throw new Error(`collect: no physics scoreboard in ${dir}: run tests/physics.rs with R_ENGINE_PARITY_RECORDS set`);
	return [physicsCategory(read(board()), 'legacy')];
}

// What the Next Generation category's coverage matrix reads: the scene files, the reflection data and the profile
// boards (streaming, touch groups, stepping, fluid forces) in this checkout. The page shows none of the profile boards
// yet, so they only note the cells they would add to; one that gets a category here counts with `rows` in place of
// `scenes`.
export function coverageInputs(root = ROOT) {
	return { scenes: readScenes(root), reflection: readReflection(root), boards: profileBoards(root) };
}

// A solver's category. Given coverage inputs ({ scenes, reflection }), it also carries the coverage matrix
// (tools/physics/coverage-matrix.mjs) of the scenarios it shows, from the same rows, so its counts agree with the groups'.
export function physicsCategory(report, solver, coverage) {
	if (report.solver !== solver) throw new Error(`collect: the ${solver} scoreboard scores the ${report.solver} solver`);
	const byGroup = new Map();
	const shown = [];
	for (const row of report.rows) {
		// (an outcome this page does not know might be a match or a miss: refuse it rather than guess)
		if (!['exact', 'within-spread', 'diverged', 'error'].includes(row.status)) throw new Error(`collect: ${row.name} has the unknown ${solver} outcome ${row.status}`);
		// (a scenario with no Roblox takes yet counts as missing; one whose takes are elsewhere than the repository cannot
		// be scored on a CI runner and is left out)
		if (physicsClass(row) !== 'missing' && (row.reference?.storage !== 'repository' || row.reference?.coverage !== 'full')) continue;
		if (physicsClass(row) !== 'missing') shown.push(row);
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
	const studio = `Roblox Studio ${report.studio.split('.').slice(0, 2).join('.')}`;
	const category = {
		id,
		name,
		match: 'A scenario matches when every frame stays within Roblox\'s own run-to-run spread.',
		roblox: roblox ? `${studio}, ${roblox}` : studio,
		// (the groups with most matching first, then by name)
		groups: [...byGroup.values()].sort((a, b) => b.match / b.total - a.match / a.total || a.name.localeCompare(b.name)),
	};
	if (coverage) category.coverage = coverageMatrix(coverage.scenes, [{ board: solver, rows: shown }, ...(coverage.boards ?? [])], coverage.reflection);
	return category;
}

// The scorer's class of a scenario: exact, within-spread or diverged as scored, and for a scenario it could not score,
// missing (no Roblox takes yet), unconfirmed (the takes or r-engine's replay could not confirm the run's schedule, or the
// takes lack the birth witness), incomplete (r-engine's and Roblox's runs did not share enough simulated time) or error.
export function physicsClass(row) {
	if (row.status !== 'error') return row.status;
	const error = row.error ?? '';
	if (error === 'missing truth') return 'missing';
	if (error === 'branch unconfirmed' || error === 'missing birth witness') return 'unconfirmed';
	if (error.startsWith('incomplete')) return 'incomplete';
	return 'error';
}

// How far a scenario that misses gets, for its small bar on the page: the frames before its first divergence, or the
// frames its run shared with Roblox's when it matched over a partial run. A scenario with neither (an error) gets a
// one-word note. The full detail stays in the scoreboard CI writes.
export function physicsMiss(row) {
	const frames = Number.isInteger(row.frames) && row.frames > 0 ? row.frames : null;
	if (row.status === 'error') return { note: physicsClass(row) };
	if (frames && Number.isInteger(row.first?.frame) && row.first.frame >= 0) return { match: Math.min(row.first.frame, frames - 1), total: frames, unit: 'frames' };
	const shared = Object.values(row.sides ?? {}).map((side) => side.alignment).filter((a) => a?.coverage === 'partial' && Number.isInteger(a.lastGridFrame) && Number.isInteger(a.requestedFrames));
	if (shared.length) {
		const total = Math.max(...shared.map((a) => a.requestedFrames));
		const match = Math.min(...shared.map((a) => a.lastGridFrame));
		if (total > 0 && match >= 0 && match < total) return { match, total, unit: 'frames' };
	}
	return { note: row.timeCoverage === 'partial' ? 'partial run' : row.status };
}

// The page with this Next Generation category in place of its own (or without one, given null), ahead of the old
// solver's category.
export function withNextgen(data, category) {
	// (a page published before the rename still calls the legacy category plain "Physics")
	const categories = data.categories.filter((c) => c.id !== SOLVERS.nextgen.id).map((c) => (c.id === SOLVERS.legacy.id ? { ...c, name: SOLVERS.legacy.name } : c));
	if (category) {
		const at = categories.findIndex((c) => c.id === SOLVERS.legacy.id);
		categories.splice(at < 0 ? categories.length : at, 0, category);
	}
	return { ...data, categories };
}

// The whole Next Generation corpus takes longer to score than CI's tests, so its own workflow (physics-corpus.yml)
// scores it and publishes the category; CI's regression gate scores only the scenes it guards. So CI's page takes
// the Next Generation category from the published page (--published), and the corpus workflow puts its fresh one into
// the published page (--nextgen <scoreboard.json> --published <parity.json>, without --records).
function main(argv) {
	const opts = { repo: process.env.GITHUB_REPOSITORY, commit: process.env.GITHUB_SHA };
	for (let i = 0; i < argv.length; i += 2) opts[argv[i].replace(/^--/, '')] = argv[i + 1];
	const published = opts.published ? read(opts.published) : null;
	if (opts.nextgen && !opts.records) {
		if (!published || !opts.out) throw new Error('usage: collect.mjs --nextgen <scoreboard.json> --published <parity.json> --out <parity.json>');
		writeFileSync(opts.out, `${JSON.stringify(withNextgen(published, physicsCategory(read(opts.nextgen), 'nextgen', coverageInputs())), null, '\t')}\n`);
		return;
	}
	if (!opts.records || !opts.out || !opts.repo || !opts.commit) throw new Error('usage: collect.mjs --records <dir> --out <parity.json> [--results <results.json>] [--published <parity.json>] [--repo <owner/name>] [--commit <sha>]');
	const collected = collect(opts.records, opts);
	const kept = published?.categories?.find((c) => c.id === SOLVERS.nextgen.id);
	const data = kept ? withNextgen(collected.data, kept) : collected.data;
	writeFileSync(opts.out, `${JSON.stringify(data, null, '\t')}\n`);
	// (compact: the probes' lines are most of a run's output)
	if (opts.results) writeFileSync(opts.results, `${JSON.stringify(collected.results)}\n`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	try { main(process.argv.slice(2)); } catch (error) { console.error(error.message); process.exit(1); }
}
