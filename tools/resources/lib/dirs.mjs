// What a run did to the folders it uses: files created and deleted, growth in bytes, temporary files left behind, and
// (sampled while it runs) the most extra space it took at once.
//
// A folder is watched with a kind: "state" (caches the tool keeps between runs, such as a module store), "out" (what
// the run was asked to write) or "temp" (its temporary folder: anything still there afterwards is left behind). In
// every kind, a `*.tmp` file still there afterwards counts as left behind too.

import fs from "node:fs";
import path from "node:path";

// A folder's path as the file system spells it (links followed, and each name in the case it has on disk); the path
// itself when it cannot be resolved (an absent folder: nothing is walked under it)
function realFolder(dir) {
	try {
		return fs.realpathSync.native(dir);
	} catch {
		return path.resolve(dir);
	}
}

// Walks `dir` and returns its files with their logical sizes, and of each what tells one file from another and one name
// of a file from another: `identity` (the file itself: its volume and index, whatever name it was reached by) and `name`
// (this name of it: the folder's real path and the name its directory lists, so the same directory entry reached through
// two spellings of a path, or through two watched folders of which one lies inside the other, is one name).
function walkDir(dir) {
	const logical = new Map();
	const entries = [];
	const walk = (folder, real, prefix) => {
		let items;
		try {
			items = fs.readdirSync(folder, { withFileTypes: true });
		} catch {
			return;
		}
		for (const entry of items) {
			const full = path.join(folder, entry.name);
			const name = path.join(real, entry.name);
			const rel = prefix ? `${prefix}/${entry.name}` : entry.name;
			if (entry.isDirectory()) walk(full, name, rel);
			else if (entry.isFile()) {
				try {
					const stat = fs.statSync(full, { bigint: true });
					const size = Number(stat.size);
					logical.set(rel, size);
					entries.push({
						rel,
						name,
						size,
						// (a file system that gives no file index: each name is a file of its own)
						identity: stat.ino === 0n ? `name:${name}` : `${stat.dev}:${stat.ino}`,
						nlink: stat.nlink,
					});
				} catch {
					// deleted while walking
				}
			}
		}
	};
	walk(dir, realFolder(dir), "");
	return { logical, entries };
}

// What each file takes on disk across the union of all snapshots in `groups` ([{ logical, entries }]): an array of
// `disk` Maps (relative path -> attributed disk bytes) parallel to `groups`.
//
// A file takes its bytes once, at the first place it was found, however many times the walks reached it:
// - through several names (hard links): none at all when it also has a name outside the union, since removing every
//   watched folder would then free nothing (e.g. a service's link to its binary, src/serve/client.rs). A newly created
//   file whose links all live inside the union (one in `state` and one in `out`) counts its full bytes once.
// - through one name reached more than once: two watched folders of which one lies inside the other, the same folder
//   watched twice, or one folder named in two spellings (another case on a file system that folds case, a link to it).
//   Counted per reach, such a file took its bytes twice; and its two reaches, taken for two names, hid a link outside.
// Logical sizes are kept untouched in each folder's `logical` map so per-path change detection still observes edits to
// linked files.
function attributeDiskBytes(groups) {
	const diskMaps = groups.map(group => new Map(group.logical));
	// identity -> { refs: [{ groupIndex, rel }], names: Set<string>, links: bigint }
	const files = new Map();
	groups.forEach((group, groupIndex) => {
		for (const item of group.entries) {
			let record = files.get(item.identity);
			if (!record) {
				record = { refs: [], names: new Set(), links: item.nlink };
				files.set(item.identity, record);
			}
			record.refs.push({ groupIndex, rel: item.rel });
			record.names.add(item.name);
			if (item.nlink > record.links) record.links = item.nlink;
		}
	});
	for (const { refs, names, links } of files.values()) {
		const outside = BigInt(names.size) < links;
		refs.forEach(({ groupIndex, rel }, index) => {
			if (outside || index > 0) diskMaps[groupIndex].set(rel, 0);
		});
	}
	return diskMaps;
}

// Every file under `dir` (relative path -> the bytes it takes there); an absent folder is empty.
export function snapshot(dir) {
	const group = walkDir(dir);
	return attributeDiskBytes([group])[0];
}

// Snapshots every watched folder together so hard links shared across folders are deduplicated over their union,
// while preserving each path's logical size for change detection.
function snapshotAll(folders) {
	const groups = folders.map(folder => walkDir(folder.dir));
	const disks = attributeDiskBytes(groups);
	return groups.map((group, index) => ({ logical: group.logical, disk: disks[index] }));
}

export function totalBytes(files) {
	const map = files instanceof Map ? files : files.disk;
	let total = 0;
	for (const size of map.values()) total += size;
	return total;
}

// How `after` differs from `before` for a folder of `kind`.
// Accepts either plain Maps (relative path -> bytes) or `{ logical, disk }` snapshots from `snapshotAll`.
export function compare(before, after, kind) {
	const beforeLogical = before instanceof Map ? before : before.logical;
	const afterLogical = after instanceof Map ? after : after.logical;
	let created = 0, deleted = 0, changed = 0, left = 0;
	const leftNames = [];
	for (const [rel, size] of afterLogical) {
		const old = beforeLogical.get(rel);
		if (old === undefined) created++;
		else if (old !== size) changed++;
		const isTemp = kind === "temp" ? old === undefined : rel.endsWith(".tmp") && old === undefined;
		if (isTemp) {
			left++;
			if (leftNames.length < 10) leftNames.push(rel);
		}
	}
	for (const rel of beforeLogical.keys()) if (!afterLogical.has(rel)) deleted++;
	const bytesBefore = totalBytes(before);
	const bytesAfter = totalBytes(after);
	return {
		created, deleted, changed, left, leftNames,
		bytesBefore, bytesAfter,
		growth: bytesAfter - bytesBefore,
		filesAfter: afterLogical.size,
	};
}

// Watches `folders` ([{ label, dir, kind }]) around a run: start() before it, sample() now and then while it runs, finish()
// after it. finish() gives the totals the metrics use and a line per folder.
export function watch(folders) {
	let before = [];
	let baseBytes = 0, peakGrowth = 0;
	const empty = () => ({ logical: new Map(), disk: new Map() });
	return {
		start() {
			before = snapshotAll(folders);
			baseBytes = before.reduce((sum, snap) => sum + totalBytes(snap), 0);
			peakGrowth = 0;
		},
		// the summed size now; cheap enough for the small folders a suite uses
		sample() {
			const bytes = snapshotAll(folders).reduce((sum, snap) => sum + totalBytes(snap), 0);
			peakGrowth = Math.max(peakGrowth, bytes - baseBytes);
		},
		finish() {
			const afterAll = snapshotAll(folders);
			const perFolder = [];
			const totals = { filesCreated: 0, filesDeleted: 0, filesLeft: 0, diskGrowth: 0, peakDiskGrowth: 0 };
			let endBytes = 0;
			folders.forEach((folder, index) => {
				const result = compare(before[index] || empty(), afterAll[index], folder.kind);
				endBytes += result.bytesAfter;
				perFolder.push({ label: folder.label, kind: folder.kind, ...result });
				totals.filesCreated += result.created;
				totals.filesDeleted += result.deleted;
				totals.filesLeft += result.left;
				totals.diskGrowth += result.growth;
			});
			totals.peakDiskGrowth = Math.max(peakGrowth, endBytes - baseBytes, 0);
			return { totals, perFolder };
		},
	};
}
