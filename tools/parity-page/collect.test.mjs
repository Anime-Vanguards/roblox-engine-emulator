// node --test tools/parity-page/collect.test.mjs: ree's collect.mjs reads the physics scoreboards as run.mjs --ci --out
// writes them, for one solver or both, and refuses anything else.
import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { physicsCategories, physicsCategory } from './collect.mjs';
import { ENGINES, renderEngine } from './render.mjs';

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

test('a partial physics comparison stays a failure and shows its authored checkpoint', () => {
	const row = { name:'chaos/chain', reference:{storage:'repository', coverage:'full'}, status:'diverged', timeCoverage:'partial',
		sides:{server:{alignment:{coverage:'partial',lastGridFrame:11,requestedFrames:240},
			notes:[{frame:240,label:'gap',scope:'authored checkpoint outside shared time',ree:['241'],roblox:[['0.00037']]}]}} };
	const category = physicsCategory({ solver:'nextgen', studio:'0.749', rows:[row] }, 'nextgen');
	assert.equal(category.groups[0].match, 0);
	const data = { schema: 1, engine: 'ree', repo: 'owner/roblox-engine-emulator', commit: '0'.repeat(40), version: null, measured: '2026-12-03T00:00:00Z', categories: [category] };
	const html = renderEngine(ENGINES[0], data, null);
	assert.match(html, /diverged; incomplete time coverage/);
	assert.match(html, /PH240 gap outside shared time \(ree 241, Studio 0\.00037\)/);
});

test('an outcome the page does not know fails', () => {
	const rows = [{ name: 'drop/cube', status: 'matches-b', reference: { storage: 'repository', coverage: 'full' } }];
	assert.throws(() => physicsCategory({ solver: 'nextgen', studio: '0.749', rows }, 'nextgen'), /unknown nextgen outcome matches-b/);
});
