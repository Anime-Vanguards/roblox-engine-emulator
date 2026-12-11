#!/usr/bin/env node
// The page CI published for a commit, for the corpus workflow (.github/workflows/physics-corpus.yml) to put its Physics
// category into: parity.json and, when there is one, results.json.gz, written to --out.
//
//   node tools/parity-page/published.mjs --sha <commit> --site <https://owner.github.io/repo> --out <dir>
//
// It takes them from the parity-page artifact of CI's newest successful run on the commit (gh, with GH_TOKEN and
// GH_REPO set), which holds the very files CI's pages job published. Without such a run or artifact (CI skipped, failed
// or not run on the commit) it reads the live page instead, which GitHub Pages' cache may serve up to 10 minutes old. It
// prints which source it used. PARITY_PAGE_GH, a JSON array, replaces the gh command (the tests use it).
import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const FILES = ['parity.json', 'results.json.gz'];

function gh(args) {
	const [command, ...prefix] = process.env.PARITY_PAGE_GH ? JSON.parse(process.env.PARITY_PAGE_GH) : ['gh'];
	return spawnSync(command, [...prefix, ...args], { encoding: 'utf8' });
}

// CI's successful runs on the commit, newest first
function ciRuns(sha) {
	const run = gh(['run', 'list', '--workflow', 'ci.yml', '--commit', sha, '--status', 'success', '--limit', '20', '--json', 'databaseId', '--jq', '.[].databaseId']);
	if (run.status !== 0) return { runs: [], why: `gh run list failed: ${(run.stderr || run.error?.message || '').trim()}` };
	return { runs: run.stdout.split(/\s+/).filter(Boolean) };
}

function fromArtifact(sha, out) {
	const { runs, why } = ciRuns(sha);
	if (!runs.length) return why ?? `no successful CI run on ${sha}`;
	for (const id of runs) {
		const dir = mkdtempSync(join(tmpdir(), 'r-engine-parity-published-'));
		try {
			const got = gh(['run', 'download', id, '--name', 'parity-page', '--dir', dir]);
			if (got.status !== 0 || !existsSync(join(dir, 'parity.json'))) continue;
			for (const file of FILES) if (existsSync(join(dir, file))) copyFileSync(join(dir, file), join(out, file));
			return { id };
		} finally {
			rmSync(dir, { recursive: true, force: true });
		}
	}
	return `no parity-page artifact on CI run ${runs.join(', ')}`;
}

async function download(url, attempts = 3) {
	for (let i = 1; ; i++) {
		try {
			const response = await fetch(url);
			if (response.status === 404) return null;
			if (!response.ok) throw new Error(`HTTP ${response.status}`);
			return Buffer.from(await response.arrayBuffer());
		} catch (error) {
			if (i >= attempts) throw new Error(`published: ${url}: ${error.message}`);
		}
	}
}

export async function published({ sha, site, out }) {
	mkdirSync(out, { recursive: true });
	const artifact = fromArtifact(sha, out);
	if (typeof artifact === 'object') return `the parity-page artifact of CI run ${artifact.id} on ${sha}`;
	const page = await download(`${site}/parity.json`);
	if (!page) throw new Error(`published: ${site}/parity.json: not found`);
	writeFileSync(join(out, 'parity.json'), page);
	const results = await download(`${site}/results.json.gz`);
	if (results) writeFileSync(join(out, 'results.json.gz'), results);
	return `${site} (${artifact}; GitHub Pages may serve a copy up to 10 minutes old)`;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const opts = {};
	const argv = process.argv.slice(2);
	for (let i = 0; i < argv.length; i += 2) opts[argv[i].replace(/^--/, '')] = argv[i + 1];
	if (!opts.sha || !opts.site || !opts.out) {
		console.error('usage: published.mjs --sha <commit> --site <url> --out <dir>');
		process.exit(1);
	}
	try {
		console.log(`published page: ${await published(opts)}`);
	} catch (error) {
		console.error(error.message);
		process.exit(1);
	}
}
