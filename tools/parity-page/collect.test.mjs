// node --test tools/parity-page/collect.test.mjs: ree's collect.mjs reads the probe records tests/parity.rs writes, with
// each probe's results, and the physics scoreboards as run.mjs --ci --out writes them, for one solver or both, and
// refuses anything else.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';
import { physicsCategories, physicsCategory, probeGroup } from './collect.mjs';
import { renderSite, validate, validateResults } from './render.mjs';

const row = (name, status, storage = 'repository') => ({ name, status, reference: { storage, coverage: 'full' } });
const board = (solver, studio) => ({ solver, studio, rows: [row('drop/cube', 'exact'), row('drop/ball', 'diverged'), row('drop/big', 'exact', 'local archive')] });

function layout(files) {
	const dir = mkdtempSync(join(tmpdir(), 'ree-parity-collect-'));
	for (const [rel, body] of Object.entries(files)) {
		mkdirSync(join(dir, rel, '..'), { recursive: true });
		writeFileSync(join(dir, rel), JSON.stringify(body));
	}
	return dir;
}

test('one solver: the top scoreboard is the default solver\'s', () => {
	const dir = layout({ 'scoreboard.json': board('legacy', '0.747.0.7471481') });
	try {
		const [physics, ...rest] = physicsCategories(dir);
		assert.equal(rest.length, 0);
		assert.equal(physics.id, 'physics');
		assert.equal(physics.roblox, 'Roblox Studio 0.747, default solver');
		// (the scenario whose takes are only in the local archive is not scored)
		assert.deepEqual(physics.groups.map((g) => [g.name, g.match, g.total]), [['drop', 1, 2]]);
	} finally {
		rmSync(dir, { recursive: true, force: true });
	}
});

test('both solvers: each one\'s own board, never the paired summary above them', () => {
	const paired = { build: 'x', solvers: {}, rows: [] };
	const dir = layout({ 'scoreboard.json': paired, 'legacy/scoreboard.json': board('legacy', '0.747.0.7471481'), 'nextgen/scoreboard.json': board('nextgen', '0.749.0.7491426+nextgen.bd28') });
	try {
		const categories = physicsCategories(dir);
		assert.deepEqual(categories.map((c) => [c.id, c.roblox]), [['physics', 'Roblox Studio 0.747, default solver'], ['physics-nextgen', 'Roblox Studio 0.749, Next Generation solver']]);
	} finally {
		rmSync(dir, { recursive: true, force: true });
	}
});

test('a missing, half or mislabelled set of scoreboards fails', () => {
	const cases = [
		[{}, /no physics scoreboard/],
		[{ 'legacy/scoreboard.json': board('legacy', '0.747.0.1') }, /without the other solver's/],
		[{ 'scoreboard.json': { build: 'x', solvers: {}, rows: [] } }, /scores the undefined solver/],
		[{ 'legacy/scoreboard.json': board('nextgen', '0.749.0.1'), 'nextgen/scoreboard.json': board('nextgen', '0.749.0.1') }, /legacy scoreboard scores the nextgen solver/],
	];
	for (const [files, error] of cases) {
		const dir = layout(files);
		try {
			assert.throws(() => physicsCategories(dir), error);
		} finally {
			rmSync(dir, { recursive: true, force: true });
		}
	}
});

test('a missed scenario is a small bar of its frames before it diverges, or that its run shared, or a one-word note', () => {
	const reference = { storage: 'repository', coverage: 'full' };
	const sides = { server: { alignment: { coverage: 'partial', lastGridFrame: 11, requestedFrames: 240 } } };
	const rows = [
		{ name: 'chaos/chain', reference, status: 'diverged', timeCoverage: 'partial', frames: 142, first: { frame: 7 }, sides },
		{ name: 'chaos/late', reference, status: 'diverged', frames: 50, first: { frame: 80 } },
		{ name: 'chaos/short', reference, status: 'exact', timeCoverage: 'partial', frames: 240, sides },
		{ name: 'chaos/broken', reference, status: 'error', error: 'a long message with numbers 0.00037 241', frames: 240 },
		{ name: 'chaos/bare', reference, status: 'diverged' },
	];
	const category = physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen');
	assert.equal(category.groups[0].match, 0);
	assert.deepEqual(category.groups[0].failing.map(({ path, ...f }) => f), [
		{ name: 'chain', match: 7, total: 142, unit: 'frames' },
		{ name: 'late', match: 49, total: 50, unit: 'frames' },
		{ name: 'short', match: 11, total: 240, unit: 'frames' },
		{ name: 'broken', note: 'error' },
		{ name: 'bare', note: 'diverged' },
	]);
	assert.equal(category.groups[0].failing[0].path, 'tools/physics/scenarios/chaos/chain.luau');
	const data = { schema: 1, engine: 'ree', repo: 'owner/roblox-engine-emulator', commit: '0'.repeat(40), version: null, measured: '2026-12-03T00:00:00Z', categories: [category] };
	assert.deepEqual(validate(data), []);
	const html = renderSite(data).find((p) => p.dir === 'physics-nextgen/chaos/').html;
	assert.match(html, /<span class="name">chain<\/span><span class="bar critical"[^>]*><span style="width:4\.93%"><\/span><\/span><span class="share">4\.9%<\/span><span class="count">7 \/ 142<\/span>/);
	assert.doesNotMatch(html, /0\.00037|incomplete time coverage/);
	// (no frame by frame results: a scenario is a row without a link)
	assert.doesNotMatch(html, /<a class="row"/);
});

test('an outcome the page does not know fails', () => {
	const rows = [{ name: 'drop/cube', status: 'matches-b', reference: { storage: 'repository', coverage: 'full' } }];
	assert.throws(() => physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen'), /unknown nextgen outcome matches-b/);
});

test('a matched scenario is listed by name among the matching ones', () => {
	const category = physicsCategory(board('legacy', '0.747.0.1'), 'legacy');
	assert.deepEqual(category.groups[0].passing, [{ name: 'cube', path: 'tools/physics/scenarios/drop/cube.luau' }]);
});

// (real probes, as probeGroup reads each one's file for the rendered directive)
const probe = (name, lines, differ) => ({ name, total: lines.length, missing: differ.length, lines, differ });

test('every probe is a case with its results: the ones that differ with their counts, the others by name', () => {
	const rows = [probe('animation_clips', ['a', 'b', 'c'], [[1, 'B']]), probe('arg_checks', ['x'], []), probe('errors', ['e1', 'e2'], [[0, null], [1, null]])];
	const made = probeGroup('client', 'Client', rows);
	assert.deepEqual(made.group, {
		name: 'Client',
		total: 3,
		match: 1,
		failing: [
			{ name: 'animation_clips', path: 'tools/parity/probes/animation_clips.luau', match: 2, total: 3 },
			{ name: 'errors', path: 'tools/parity/probes/errors.luau', match: 0, total: 2 },
		],
		passing: [{ name: 'arg_checks', path: 'tools/parity/probes/arg_checks.luau' }],
	});
	assert.deepEqual({ ...made.results }, {
		animation_clips: { lines: ['a', 'b', 'c'], differ: [[1, 'B']] },
		arg_checks: { lines: ['x'], differ: [] },
		errors: { lines: ['e1', 'e2'], differ: [[0, null], [1, null]] },
	});
	const data = { schema: 1, engine: 'ree', repo: 'o/r', commit: 'c', measured: 'm', categories: [{ id: 'scripts', name: 'Script API', match: 'm', roblox: 'r', groups: [made.group] }] };
	assert.deepEqual(validate(data), []);
	assert.deepEqual(validateResults(data, { schema: 1, engine: 'ree', commit: 'c', categories: { scripts: { Client: made.results } } }), []);
	// (loopback probes live in their own folder)
	assert.equal(probeGroup('loopback', 'Client and server', [probe('character_placement', ['a'], [])]).group.passing[0].path, 'tools/parity/probes/loopback/character_placement.luau');
});

test('the command writes parity.json and, with --results, the results that go with it', () => {
	const records = layout({
		'probes-client.json': [probe('animation_clips', ['a', 'b', 'c'], [[1, 'B']]), probe('arg_checks', ['x'], [])],
		'probes-server.json': [probe('animation_clips', ['a'], [])],
		'probes-loopback.json': [probe('character_placement', ['a'], [[0, null]])],
		'physics/scoreboard.json': board('legacy', '0.747.0.1'),
	});
	try {
		const out = join(records, 'parity.json'), results = join(records, 'results.json');
		const run = spawnSync(process.execPath, [fileURLToPath(new URL('./collect.mjs', import.meta.url)), '--records', records, '--out', out, '--results', results, '--repo', 'o/r', '--commit', 'c'], { encoding: 'utf8' });
		assert.equal(run.status, 0, run.stderr);
		const data = JSON.parse(readFileSync(out, 'utf8')), written = JSON.parse(readFileSync(results, 'utf8'));
		assert.deepEqual(validate(data), []);
		assert.deepEqual(validateResults(data, written), []);
		assert.deepEqual(data.categories.map((c) => c.id), ['scripts', 'physics']);
		assert.deepEqual(Object.keys(written.categories.scripts), ['Client', 'Server', 'Client and server']);
		assert.deepEqual(written.categories.scripts.Client.animation_clips, { lines: ['a', 'b', 'c'], differ: [[1, 'B']] });
	} finally {
		rmSync(records, { recursive: true, force: true });
	}
});

test('records without lines give counts alone, and records whose lines disagree with their counts fail', () => {
	const made = probeGroup('server', 'Server', [{ name: 'animation_clips', total: 3, missing: 1 }]);
	assert.equal(made.group.failing[0].match, 2);
	assert.deepEqual(Object.keys(made.results), []);
	assert.throws(() => probeGroup('server', 'Server', [{ ...probe('animation_clips', ['a', 'b'], [[1, null]]), missing: 2 }]), /counts 2 \/ 2 but lists 1 \/ 2/);
});
