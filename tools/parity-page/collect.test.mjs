// node --test tools/parity-page/collect.test.mjs: r-engine's collect.mjs reads the probe records tests/parity.rs writes, with
// each probe's results, and the physics scoreboards as run.mjs --ci --out writes them, for one solver or both, and
// refuses anything else; its Networking category counts each listed probe once and leaves no remote or replication
// probe out.
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';
import { NETWORKING, networkingCategory, physicsCategories, physicsCategory, probeGroup } from './collect.mjs';
import { renderSite, validate, validateResults } from './render.mjs';
import { profileLabel } from '../physics/coverage-matrix.mjs';

const PARITY = join(dirname(fileURLToPath(import.meta.url)), '..', 'parity');

const row = (name, status, storage = 'repository') => ({ name, status, reference: { storage, coverage: 'full' } });
const board = (solver, studio) => ({ solver, studio, rows: [row('drop/cube', 'exact'), row('drop/ball', 'diverged'), row('drop/big', 'exact', 'local archive')] });

function layout(files) {
	const dir = mkdtempSync(join(tmpdir(), 'r-engine-parity-collect-'));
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
		// (the Next Generation solver, r-engine's target, first and named plainly Physics)
		assert.deepEqual(categories.map((c) => [c.id, c.name, c.roblox]), [['physics-nextgen', 'Physics', 'Roblox Studio 0.749'], ['physics', 'Physics, old solver', 'Roblox Studio 0.747, default solver']]);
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
	const data = { schema: 1, engine: 'r-engine', repo: 'owner/r-engine', commit: '0'.repeat(40), version: null, measured: '2026-12-03T00:00:00Z', categories: [category] };
	assert.deepEqual(validate(data), []);
	const html = renderSite(data).find((p) => p.dir === 'physics-nextgen/chaos/').html;
	assert.match(html, /<span class="name">chain<\/span><span class="bar critical"[^>]*><span style="width:4\.93%"><\/span><\/span><span class="share">4\.9%<\/span><span class="count">7 \/ 142<\/span>/);
	assert.doesNotMatch(html, /0\.00037|incomplete time coverage/);
	// (no frame by frame results: a scenario is a row without a link)
	assert.doesNotMatch(html, /<a class="row"/);
});

test('a scenario the scorer could not score shows its class: missing, unconfirmed, incomplete or error', () => {
	const reference = { storage: 'repository', coverage: 'full' };
	const rows = [
		{ name: 'drop/cube', reference, status: 'exact' },
		{ name: 'drop/near', reference, status: 'within-spread' },
		// (no Roblox takes yet: counted, though it has no reference at all)
		{ name: 'drop/new', status: 'error', error: 'missing truth' },
		{ name: 'drop/branch', reference, status: 'error', error: 'branch unconfirmed' },
		{ name: 'drop/old', reference, status: 'error', error: 'missing birth witness' },
		{ name: 'drop/short', reference, status: 'error', error: 'incomplete simulated-time coverage' },
		{ name: 'drop/phase', reference, status: 'error', error: 'incomplete birth-phase coverage' },
		{ name: 'drop/odd', reference, status: 'error', error: 'Full reference unavailable. Restore object 0123' },
		// (takes only in a local archive: a CI runner cannot score it, so it is left out)
		{ name: 'drop/far', reference: { storage: 'local archive', coverage: 'full' }, status: 'error', error: 'branch unconfirmed' },
	];
	const [group] = physicsCategory({ solver: 'nextgen', studio: '0.749.0.7491426', rows }, 'nextgen').groups;
	assert.deepEqual([group.match, group.total], [2, 8]);
	assert.deepEqual(group.failing.map((f) => [f.name, f.note]), [['new', 'missing'], ['branch', 'unconfirmed'], ['old', 'unconfirmed'], ['short', 'incomplete'], ['phase', 'incomplete'], ['odd', 'error']]);
});

test('an outcome the page does not know fails', () => {
	const rows = [{ name: 'drop/cube', status: 'matches-b', reference: { storage: 'repository', coverage: 'full' } }];
	assert.throws(() => physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen'), /unknown nextgen outcome matches-b/);
});

test('a matched scenario is listed by name among the matching ones', () => {
	const category = physicsCategory(board('legacy', '0.747.0.1'), 'legacy');
	assert.deepEqual(category.groups[0].passing, [{ name: 'cube', path: 'tools/physics/scenarios/drop/cube.luau' }]);
});

test('the coverage matrix counts the scenarios the category shows, exact only when scored exact', () => {
	const reference = { storage: 'repository', coverage: 'full' };
	const scene = (name, body) => ({ name, text: `-- physics: frames=10 context=server tags=t\n-- ${name}.\n${body}\nPH.run()\n` });
	const rope = 'local r = Instance.new("RopeConstraint")';
	const scenes = [
		scene('drop/rope-a', rope), scene('drop/rope-b', rope), scene('drop/rope-c', rope), scene('drop/rope-d', rope),
		scene('drop/rope-far', rope), scene('drop/rope-new', rope), scene('fuzz/rope-1', rope),
		scene('drop/hinge', 'local h = Instance.new("HingeConstraint")'),
	];
	const rows = [
		{ name: 'drop/rope-a', reference, status: 'exact' },
		{ name: 'drop/rope-b', reference, status: 'within-spread' },
		{ name: 'drop/rope-c', reference, status: 'within-spread', timeCoverage: 'partial' },
		{ name: 'drop/rope-d', reference, status: 'error', error: 'branch unconfirmed' },
		// (left out like the category leaves them out: takes only in a local archive, no takes yet)
		{ name: 'drop/rope-far', reference: { storage: 'local archive', coverage: 'full' }, status: 'exact' },
		{ name: 'drop/rope-new', status: 'error', error: 'missing truth' },
		{ name: 'fuzz/rope-1', reference, status: 'exact' },
		{ name: 'drop/hinge', reference, status: 'diverged' },
	];
	const reflection = { classes: [
		{ name: 'Instance' }, { name: 'Constraint', superclass: 'Instance' },
		{ name: 'RopeConstraint', superclass: 'Constraint' }, { name: 'HingeConstraint', superclass: 'Constraint' }, { name: 'PlaneConstraint', superclass: 'Constraint' },
	] };
	const { coverage } = physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen', { scenes: [...scenes].reverse(), reflection });
	assert.deepEqual(coverage.scenes, ['drop/hinge', 'drop/rope-a', 'drop/rope-b', 'drop/rope-c', 'drop/rope-d', 'fuzz/rope-1']);
	const cell = (name) => coverage.cells.find((c) => c.cell === name);
	// (fuzz counts as a scene but not toward the level; exact is status exact alone; matched also needs a full run)
	assert.deepEqual(cell('RopeConstraint'), { group: 'Constraints', cell: 'RopeConstraint', level: 'covered', legacy: false, scenes: [1, 2, 3, 4, 5], targeted: 4, exact: 2, matched: 3 });
	assert.deepEqual([cell('HingeConstraint').level, cell('HingeConstraint').scenes], ['thin', [0]]);
	assert.deepEqual([cell('PlaneConstraint').level, cell('PlaneConstraint').scenes], ['0', []]);
	// (cells in the matrix's group order, then by name; the same inputs give the same bytes)
	const constraints = coverage.cells.filter((c) => c.group === 'Constraints').map((c) => c.cell);
	assert.deepEqual(constraints, [...constraints].sort());
	assert.deepEqual([...new Set(coverage.cells.map((c) => c.group))], ['Constraints', 'Controllers', 'Shapes', 'Part properties', 'Runtime writes', 'Joints', 'Scale', 'Environment', 'Game idioms']);
	const again = physicsCategory({ solver: 'nextgen', studio: '0.749', rows: [...rows].reverse() }, 'nextgen', { scenes, reflection }).coverage;
	assert.equal(JSON.stringify(again), JSON.stringify(coverage));
	// (without coverage inputs, as for the old solver, the category carries none)
	assert.equal(physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen').coverage, undefined);
});

test('a profile board the page does not show notes the cells it would add to, at 0 or thin, and counts nothing', () => {
	const reference = { storage: 'repository', coverage: 'full' };
	const scene = (name, body) => ({ name, text: `-- physics: frames=10 context=server tags=t\n-- ${name}.\n${body}\nPH.run()\n` });
	const scenes = [
		scene('drop/rope', 'local r = Instance.new("RopeConstraint")'),
		scene('edge/stream-far', 'local r = Instance.new("RopeConstraint")\nworkspace.StreamingEnabled = true'),
		scene('edge/stream-near', 'workspace.StreamingEnabled = true'),
	];
	const rows = [{ name: 'drop/rope', reference, status: 'exact' }];
	const reflection = { classes: [
		{ name: 'Instance' }, { name: 'Constraint', superclass: 'Instance' },
		{ name: 'RopeConstraint', superclass: 'Constraint', permits: { New: 'Basic' } },
		// (a class a script cannot create gets no cell)
		{ name: 'OldConstraint', superclass: 'Constraint', permits: [] },
	] };
	const boards = [{ board: 'streaming 256', scenes: ['edge/stream-far', 'edge/stream-near'] }];
	const { coverage } = physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen', { scenes, reflection, boards });
	const cell = (name) => coverage.cells.find((c) => c.cell === name);
	assert.deepEqual(coverage.scenes, ['drop/rope']);
	assert.deepEqual(cell('streaming (ReplicationFocus, StreamingEnabled)'), { group: 'Environment', cell: 'streaming (ReplicationFocus, StreamingEnabled)', level: '0', legacy: false, scenes: [], targeted: 0, exact: 0, matched: 0,
		elsewhere: { boards: ['streaming 256'], scenes: ['edge/stream-far', 'edge/stream-near'] } });
	// (the rope cell is thin on its own scene: the profile board's rope scene adds a note, not a count)
	assert.deepEqual(cell('RopeConstraint'), { group: 'Constraints', cell: 'RopeConstraint', level: 'thin', legacy: false, scenes: [0], targeted: 1, exact: 1, matched: 1,
		elsewhere: { boards: ['streaming 256'], scenes: ['edge/stream-far'] } });
	assert.equal(cell('OldConstraint'), undefined);
	// (once the page shows that board, its rows count like the default board's)
	const counted = physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen', { scenes, reflection, boards: [{ board: 'streaming 256', rows: [{ name: 'edge/stream-far', reference, status: 'diverged' }] }] }).coverage;
	assert.deepEqual([counted.scenes, counted.cells.find((c) => c.cell === 'RopeConstraint').scenes], [['drop/rope', 'edge/stream-far'], [0, 1]]);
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
	const data = { schema: 1, engine: 'r-engine', repo: 'o/r', commit: 'c', measured: 'm', categories: [{ id: 'scripts', name: 'Script API', match: 'm', roblox: 'r', groups: [made.group] }] };
	assert.deepEqual(validate(data), []);
	assert.deepEqual(validateResults(data, { schema: 1, engine: 'r-engine', commit: 'c', categories: { scripts: { Client: made.results } } }), []);
	// (loopback probes live in their own folder)
	assert.equal(probeGroup('loopback', 'Client and server', [probe('character_placement', ['a'], [])]).group.passing[0].path, 'tools/parity/probes/loopback/character_placement.luau');
});

test('the command writes parity.json and, with --results, the results that go with it', () => {
	// (the probes Networking lists have records too: it fails on a listed probe without one)
	const net = networkingRows({ 'loopback:remote_values': 1 });
	const records = layout({
		'probes-client.json': [probe('animation_clips', ['a', 'b', 'c'], [[1, 'B']]), probe('arg_checks', ['x'], []), ...net.client],
		'probes-server.json': [probe('animation_clips', ['a'], []), ...net.server],
		'probes-loopback.json': [probe('character_placement', ['a'], [[0, null]]), ...net.loopback],
		'physics/scoreboard.json': board('legacy', '0.747.0.1'),
	});
	try {
		const out = join(records, 'parity.json'), results = join(records, 'results.json');
		const run = spawnSync(process.execPath, [fileURLToPath(new URL('./collect.mjs', import.meta.url)), '--records', records, '--out', out, '--results', results, '--repo', 'o/r', '--commit', 'c'], { encoding: 'utf8' });
		assert.equal(run.status, 0, run.stderr);
		const data = JSON.parse(readFileSync(out, 'utf8')), written = JSON.parse(readFileSync(results, 'utf8'));
		assert.deepEqual(validate(data), []);
		assert.deepEqual(validateResults(data, written), []);
		assert.deepEqual(data.categories.map((c) => c.id), ['scripts', 'networking', 'physics']);
		assert.deepEqual(written.categories.networking['Remote arguments']['loopback/remote_values'].differ, [[0, null]]);
		assert.deepEqual(Object.keys(written.categories.scripts), ['Client', 'Server', 'Client and server']);
		assert.deepEqual(written.categories.scripts.Client.animation_clips, { lines: ['a', 'b', 'c'], differ: [[1, 'B']] });
	} finally {
		rmSync(records, { recursive: true, force: true });
	}
});

test('CI keeps the published Next Generation category, and the corpus workflow puts a fresh one into the published page', () => {
	const net = networkingRows();
	const records = layout({
		'probes-client.json': [probe('arg_checks', ['x'], []), ...net.client],
		'probes-server.json': [probe('animation_clips', ['a'], []), ...net.server],
		'probes-loopback.json': [probe('character_placement', ['a'], []), ...net.loopback],
		'physics/legacy/scoreboard.json': board('legacy', '0.747.0.1'),
		// (the regression gate's few scenes: never the page's Next Generation category when the page is published)
		'physics/nextgen/scoreboard.json': { solver: 'nextgen', studio: '0.749.0.1', rows: [row('seed/one', 'exact')] },
		'corpus.json': { solver: 'nextgen', studio: '0.749.0.1', rows: [row('drop/cube', 'exact'), row('drop/ball', 'diverged'), row('chaos/pile', 'exact')] },
	});
	const collectCli = (...args) => spawnSync(process.execPath, [fileURLToPath(new URL('./collect.mjs', import.meta.url)), ...args], { encoding: 'utf8' });
	try {
		const ids = (file) => JSON.parse(readFileSync(file, 'utf8')).categories.map((c) => [c.id, c.groups.map((g) => g.name).join()]);
		const networking = ['networking', NETWORKING.map((g) => g.name).join()];
		const first = join(records, 'first.json');
		const made = collectCli('--records', records, '--out', first, '--repo', 'o/r', '--commit', 'c');
		assert.equal(made.status, 0, made.stderr);
		assert.deepEqual(ids(first), [['scripts', 'Client,Server,Client and server'], networking, ['physics-nextgen', 'seed'], ['physics', 'drop']]);
		// (the corpus workflow: the published page with the whole corpus's category)
		const corpus = join(records, 'corpus-page.json');
		const run = collectCli('--nextgen', join(records, 'corpus.json'), '--published', first, '--out', corpus);
		assert.equal(run.status, 0, run.stderr);
		assert.deepEqual(ids(corpus), [['scripts', 'Client,Server,Client and server'], networking, ['physics-nextgen', 'chaos,drop'], ['physics', 'drop']]);
		assert.deepEqual(validate(JSON.parse(readFileSync(corpus, 'utf8'))), []);
		// (CI's next page keeps it)
		const next = join(records, 'next.json');
		assert.equal(collectCli('--records', records, '--out', next, '--published', corpus, '--repo', 'o/r', '--commit', 'd').status, 0);
		assert.deepEqual(ids(next), ids(corpus));
		assert.equal(JSON.parse(readFileSync(next, 'utf8')).commit, 'd');
		assert.notEqual(collectCli('--nextgen', join(records, 'corpus.json'), '--out', next).status, 0);
		// (a page published before the rename: legacy first, as plain "Physics")
		const old = JSON.parse(readFileSync(first, 'utf8')), legacy = old.categories.find((c) => c.id === 'physics');
		const net0 = old.categories.find((c) => c.id === 'networking');
		old.categories = [old.categories[0], net0, { ...legacy, name: 'Physics' }, old.categories.find((c) => c.id === 'physics-nextgen')];
		writeFileSync(join(records, 'old.json'), JSON.stringify(old));
		assert.equal(collectCli('--nextgen', join(records, 'corpus.json'), '--published', join(records, 'old.json'), '--out', corpus).status, 0);
		assert.deepEqual(JSON.parse(readFileSync(corpus, 'utf8')).categories.map((c) => [c.id, c.name]), [['scripts', 'Script API'], ['networking', net0.name], ['physics-nextgen', 'Physics'], ['physics', 'Physics, old solver']]);
	} finally {
		rmSync(records, { recursive: true, force: true });
	}
});

// The corpus workflow's page job checks out only the paths in its sparse-checkout list (non-cone patterns), so
// collect.mjs --nextgen must run in a copy that holds those tracked files and nothing else
test('the corpus workflow checks out everything collect.mjs --nextgen reads', () => {
	const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
	const workflow = readFileSync(join(root, '.github/workflows/physics-corpus.yml'), 'utf8').replaceAll('\r\n', '\n');
	const job = workflow.slice(workflow.indexOf('\n  build:'));
	assert.match(job, /sparse-checkout-cone-mode: false/);
	const list = /sparse-checkout: \|\n((?: {12}\S+\n)+)/.exec(job);
	assert.ok(list, 'the build job lists its sparse-checkout paths');
	const patterns = list[1].trim().split(/\s+/).map((pattern) => {
		const body = pattern.replace(/^\//, '').replace(/\/$/, '').replace(/[.+?^${}()|[\]\\]/g, '\\$&').replaceAll('*', '[^/]*');
		return new RegExp(`^${body}${pattern.endsWith('/') ? '/' : '$'}`);
	});
	const tracked = spawnSync('git', ['ls-files', '-z'], { cwd: root, encoding: 'utf8', maxBuffer: 1 << 28 });
	assert.equal(tracked.status, 0, tracked.stderr);
	const sparse = mkdtempSync(join(tmpdir(), 'r-engine-parity-sparse-'));
	const net = networkingRows();
	const records = layout({
		'probes-client.json': [probe('arg_checks', ['x'], []), ...net.client],
		'probes-server.json': [probe('animation_clips', ['a'], []), ...net.server],
		'probes-loopback.json': [probe('character_placement', ['a'], []), ...net.loopback],
		'physics/scoreboard.json': board('legacy', '0.747.0.1'),
		'corpus.json': { solver: 'nextgen', studio: '0.749.0.1', rows: [row('drop/cube', 'exact'), row('chaos/pile', 'diverged')] },
	});
	try {
		let copied = 0;
		for (const rel of tracked.stdout.split('\0').filter((rel) => patterns.some((re) => re.test(rel)))) {
			mkdirSync(join(sparse, rel, '..'), { recursive: true });
			copyFileSync(join(root, rel), join(sparse, rel));
			copied++;
		}
		assert.ok(copied > 0);
		const page = (...args) => spawnSync(process.execPath, args, { encoding: 'utf8' });
		const published = join(records, 'published.json');
		const made = page(fileURLToPath(new URL('./collect.mjs', import.meta.url)), '--records', records, '--out', published, '--repo', 'o/r', '--commit', 'c');
		assert.equal(made.status, 0, made.stderr);
		const out = join(records, 'parity.json');
		const run = page(join(sparse, 'tools/parity-page/collect.mjs'), '--nextgen', join(records, 'corpus.json'), '--published', published, '--out', out);
		assert.equal(run.status, 0, run.stderr);
		const nextgen = JSON.parse(readFileSync(out, 'utf8')).categories.find((c) => c.id === 'physics-nextgen');
		assert.ok(nextgen.coverage?.cells?.length > 0, 'the corpus category carries its coverage matrix');
		const built = page(join(sparse, 'tools/parity-page/build.mjs'), '--data', out, '--out', join(records, 'site'));
		assert.equal(built.status, 0, built.stderr);
	} finally {
		rmSync(sparse, { recursive: true, force: true });
		rmSync(records, { recursive: true, force: true });
	}
});

// CI's pages job publishes the Physics category it read from the published page while its tests ran: a corpus page that
// went up before it would be replaced by that older category, so the corpus reads the published page after CI is done
test('the corpus workflow reads the published page only after CI\'s runs on its commit have completed', () => {
	const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
	const workflow = readFileSync(join(root, '.github/workflows/physics-corpus.yml'), 'utf8').replaceAll('\r\n', '\n');
	const job = workflow.slice(workflow.indexOf('\n  build:'), workflow.indexOf('\n  pages:'));
	assert.match(job, /\n {6}actions: read\n/);
	const wait = job.indexOf('gh run list --workflow ci.yml --commit "$GITHUB_SHA"');
	assert.ok(wait > 0, 'the build job lists CI\'s runs on its commit');
	const read = job.indexOf('node tools/parity-page/published.mjs --sha "$GITHUB_SHA"');
	assert.ok(read > 0 && !/curl\b/.test(job), 'it reads the published page through published.mjs alone');
	assert.ok(wait < read, 'it waits before it reads the published page');
	assert.match(job, /GH_TOKEN: \$\{\{ github\.token \}\}\n {10}GH_REPO: \$\{\{ github\.repository \}\}\n {8}run: \|\n {10}node tools\/parity-page\/published\.mjs/);
	// (all of CI's runs on the commit, any conclusion; a commit CI did not run on; a bound below the job's timeout)
	assert.match(job, /select\(\.status != "completed"\)/);
	assert.match(job, /"\$total" -eq 0 \] && \[ "\$SECONDS" -ge 120 \]/);
	const bound = Number(/"\$SECONDS" -ge (\d+) \]; then echo "::warning::/.exec(job)?.[1]);
	assert.ok(bound > 0 && bound / 60 + 10 <= Number(/timeout-minutes: (\d+)/.exec(job)[1]));
});

// A stand-in for gh: `run list` prints the run ids in FAKE_GH_RUNS (or fails when it is "fail"), and `run download <id>`
// writes CI's page files for the ids in FAKE_GH_ARTIFACTS and fails for the others, as an expired artifact does
const FAKE_GH = `
import { appendFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
const args = process.argv.slice(2);
appendFileSync(process.env.FAKE_GH_LOG, JSON.stringify(args) + '\\n');
if (args[0] === 'run' && args[1] === 'list') {
	if (process.env.FAKE_GH_RUNS === 'fail') { console.error('HTTP 401'); process.exit(1); }
	console.log(process.env.FAKE_GH_RUNS.split(',').filter(Boolean).join('\\n'));
} else if (args[0] === 'run' && args[1] === 'download' && process.env.FAKE_GH_ARTIFACTS.split(',').includes(args[2])) {
	const dir = args[args.indexOf('--dir') + 1];
	mkdirSync(dir, { recursive: true });
	writeFileSync(join(dir, 'parity.json'), JSON.stringify({ commit: 'ci-' + args[2] }));
	writeFileSync(join(dir, 'results.json.gz'), 'results of ' + args[2]);
	writeFileSync(join(dir, 'index.html'), '<p>site</p>');
} else { console.error('no artifact'); process.exit(1); }
`;

test('the published page is CI\'s parity-page artifact for the commit, and the live page only without one', async () => {
	const dir = mkdtempSync(join(tmpdir(), 'r-engine-parity-published-test-'));
	const fake = join(dir, 'gh.mjs');
	writeFileSync(fake, FAKE_GH);
	const env = { ...process.env, PARITY_PAGE_GH: JSON.stringify([process.execPath, fake]), FAKE_GH_LOG: join(dir, 'gh.log') };
	const cli = fileURLToPath(new URL('./published.mjs', import.meta.url));
	const live = createServer((req, res) => {
		if (req.url === '/repo/parity.json') res.end(JSON.stringify({ commit: 'live' }));
		else { res.statusCode = 404; res.end(); }
	});
	await new Promise((ok) => live.listen(0, '127.0.0.1', ok));
	const site = `http://127.0.0.1:${live.address().port}/repo`;
	const run = (name, runs, artifacts) => new Promise((ok) => {
		const out = join(dir, name);
		const child = spawn(process.execPath, [cli, '--sha', 'abc123', '--site', site, '--out', out], { env: { ...env, FAKE_GH_RUNS: runs, FAKE_GH_ARTIFACTS: artifacts } });
		let stdout = '', stderr = '';
		child.stdout.on('data', (d) => (stdout += d));
		child.stderr.on('data', (d) => (stderr += d));
		child.on('close', (status) => ok({ status, stdout, stderr, out, page: existsSync(join(out, 'parity.json')) ? JSON.parse(readFileSync(join(out, 'parity.json'), 'utf8')).commit : null, results: existsSync(join(out, 'results.json.gz')) }));
	});
	try {
		// (CI's newest successful run lost its artifact; the next one has it: its files, not the live page's)
		const ci = await run('ci', '222,111', '111');
		assert.equal(ci.status, 0, ci.stderr);
		assert.equal(ci.page, 'ci-111');
		assert.ok(ci.results);
		assert.ok(!existsSync(join(ci.out, 'index.html')));
		assert.match(ci.stdout, /^published page: the parity-page artifact of CI run 111 on abc123$/m);
		const calls = readFileSync(join(dir, 'gh.log'), 'utf8').trim().split('\n').map((line) => JSON.parse(line));
		assert.deepEqual(calls[0].slice(0, 8), ['run', 'list', '--workflow', 'ci.yml', '--commit', 'abc123', '--status', 'success']);
		assert.deepEqual(calls.slice(1).map((c) => c.slice(0, 5)), [['run', 'download', '222', '--name', 'parity-page'], ['run', 'download', '111', '--name', 'parity-page']]);
		// (no successful CI run on the commit, or no artifact on any, or gh failing: the live page, said so)
		for (const [name, runs, artifacts, why] of [['none', '', '', 'no successful CI run on abc123'], ['expired', '333', '', 'no parity-page artifact on CI run 333'], ['gh-fails', 'fail', '', 'gh run list failed: HTTP 401']]) {
			const got = await run(name, runs, artifacts);
			assert.equal(got.status, 0, got.stderr);
			assert.equal(got.page, 'live');
			assert.ok(!got.results, 'the live page has no results.json.gz here');
			assert.ok(got.stdout.startsWith(`published page: ${site} (${why}; GitHub Pages may serve`), got.stdout);
		}
		// (no CI artifact and no live page: nothing to build on)
		live.close();
		const lost = await run('lost', '', '');
		assert.notEqual(lost.status, 0);
	} finally {
		live.close();
		rmSync(dir, { recursive: true, force: true });
	}
});

test('records without lines give counts alone, and records whose lines disagree with their counts fail', () => {
	const made = probeGroup('server', 'Server', [{ name: 'animation_clips', total: 3, missing: 1 }]);
	assert.equal(made.group.failing[0].match, 2);
	assert.deepEqual(Object.keys(made.results), []);
	assert.throws(() => probeGroup('server', 'Server', [{ ...probe('animation_clips', ['a', 'b'], [[1, null]]), missing: 2 }]), /counts 2 \/ 2 but lists 1 \/ 2/);
});

// Records as tests/parity.rs writes them for every probe Networking lists (a probes/ probe in the client and server sets, a
// paired one in the loopback set), ten lines each, all matching unless `missing` gives how many of the first differ (the
// first printed by neither engine, the others printed differently)
function networkingRows(missing = {}) {
	const rows = { client: [], server: [], loopback: [] };
	for (const { probes } of NETWORKING) {
		for (const probe of probes) {
			const paired = probe.startsWith('loopback/');
			const name = paired ? probe.slice('loopback/'.length) : probe;
			for (const set of paired ? ['loopback'] : ['client', 'server']) {
				const differ = Array.from({ length: missing[`${set}:${name}`] ?? 0 }, (_, index) => [index, index === 0 ? null : `${name} ${index} r-engine`]);
				const lines = Array.from({ length: 10 }, (_, index) => `${name} ${index}`);
				rows[set].push({ name, total: lines.length, missing: differ.length, lines, differ });
			}
		}
	}
	return rows;
}

test('every probe Networking lists exists and has a capture', () => {
	for (const { probes } of NETWORKING) {
		for (const probe of probes) {
			assert.ok(existsSync(join(PARITY, 'probes', `${probe}.luau`)), `${probe}: no probe file`);
			const captures = probe.startsWith('loopback/') ? [join(PARITY, 'expected', `${probe}.txt`)] : [join(PARITY, 'expected', `${probe}.txt`), join(PARITY, 'expected', 'server', `${probe}.txt`)];
			assert.ok(captures.some(existsSync), `${probe}: no capture`);
		}
	}
});

test('no remote, replication or several-client probe is left out of Networking', () => {
	const listed = new Set(NETWORKING.flatMap((group) => group.probes));
	const named = /^(remote_|replicat|clients_)/;
	const left = [
		...readdirSync(join(PARITY, 'probes')).filter((file) => named.test(file)).map((file) => file.replace(/\.luau$/, '')),
		...readdirSync(join(PARITY, 'probes', 'loopback')).filter((file) => named.test(file)).map((file) => `loopback/${file.replace(/\.luau$/, '')}`),
	].filter((probe) => !listed.has(probe));
	assert.deepEqual(left, []);
});

test('Networking: one case a probe, in the listed groups, a side that differs failing its probe', () => {
	const all = networkingCategory(networkingRows()).category;
	assert.deepEqual(all.groups.map((g) => g.name), NETWORKING.map((g) => g.name));
	for (const [index, g] of all.groups.entries()) {
		assert.deepEqual([g.match, g.total, g.failing], [NETWORKING[index].probes.length, NETWORKING[index].probes.length, []]);
		assert.deepEqual(g.passing.map((p) => p.name), NETWORKING[index].probes);
	}
	assert.match(all.roblox, /^Roblox Studio \d+\.\d+/);
	const made = networkingCategory(networkingRows({ 'server:json': 2, 'loopback:remote_values': 3, 'client:remote_call_order': 1, 'server:remote_call_order': 4 }));
	const some = made.category;
	const failing = some.groups.flatMap((g) => g.failing.map((f) => [g.name, f.name, f.match, f.total]));
	assert.deepEqual(failing, [
		['Remote arguments', 'loopback/remote_values', 7, 10],
		['Remote calls and timing', 'remote_call_order', 15, 20],
		['Encoding', 'json', 18, 20],
	]);
	assert.equal(some.groups.find((g) => g.name === 'Remote calls and timing').failing[0].path, 'tools/parity/probes/remote_call_order.luau');
	const data = { schema: 1, engine: 'r-engine', repo: 'owner/r-engine', commit: '0'.repeat(40), version: null, measured: '2026-12-04T00:00:00Z', categories: [some] };
	assert.deepEqual(validate(data), []);
	// (results: a probes/ probe's client lines, then its server lines, each named by its side; a paired probe's as they are)
	const calls = made.results['Remote calls and timing'].remote_call_order;
	assert.equal(calls.lines.length, 20);
	assert.deepEqual([calls.lines[0], calls.lines[10]], ['client: remote_call_order 0', 'server: remote_call_order 0']);
	assert.deepEqual(calls.differ, [[0, null], [10, null], [11, 'server: remote_call_order 1 r-engine'], [12, 'server: remote_call_order 2 r-engine'], [13, 'server: remote_call_order 3 r-engine']]);
	assert.deepEqual(made.results['Remote arguments']['loopback/remote_values'].differ, [[0, null], [1, 'remote_values 1 r-engine'], [2, 'remote_values 2 r-engine']]);
	assert.deepEqual(validateResults(data, { schema: 1, engine: 'r-engine', commit: data.commit, categories: { networking: made.results } }), []);
});

test('Networking fails on a listed probe with no record', () => {
	const rows = networkingRows();
	rows.loopback = rows.loopback.filter((row) => row.name !== 'remote_values');
	assert.throws(() => networkingCategory(rows), /loopback\/remote_values has no record/);
});

test('a profile board is named by what differs from the default board', () => {
	assert.equal(profileLabel('nextgen-enabled-streaming-256'), 'streaming 256');
	assert.equal(profileLabel('nextgen-enabled-streaming-off-fluid-experimental'), 'fluid forces Experimental');
	assert.equal(profileLabel('nextgen-enabled-streaming-off-touchgroups-on'), 'touch groups on');
	assert.equal(profileLabel('nextgen-disabled-streaming-off'), 'NextGen Disabled');
	assert.equal(profileLabel('nextgen-enabled-streaming-64-stepping-fixed-touchgroups-off'), 'streaming 64, stepping Fixed, touch groups off');
	assert.equal(profileLabel('nextgen-enabled-streaming-off-wind-high'), 'wind high');
	assert.equal(profileLabel('measure-contact'), 'measure-contact');
});
