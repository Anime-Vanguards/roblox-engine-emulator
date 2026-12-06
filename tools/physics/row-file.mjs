// A full NextGen board's rows hold about 150 MB of JSON, most of it per-side detail (sides, clocks), and well over 1 GB
// as objects. The scorer appends each finished row to a JSONL file and keeps only the rest of its fields in memory;
// `sides` and `clocks` are read back from the file when something asks for them (the last row read stays parsed).
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
import { createHash, randomUUID } from "node:crypto";

const detail = ["sides", "clocks"];
const span = Symbol("row span");

export function rowFile(file) {
	const fd = fs.openSync(file, "w+");
	const spans = [];
	let end = 0, lastIndex = -1, last = null;
	const read = i => {
		const [start, length] = spans[i];
		const buffer = Buffer.allocUnsafe(length);
		let done = 0;
		while (done < length) done += fs.readSync(fd, buffer, done, length - done, start + done);
		return buffer;
	};
	const full = i => {
		if (lastIndex !== i) { last = JSON.parse(read(i).toString("utf8")); lastIndex = i; }
		return last;
	};
	const rows = [];
	return {
		rows,
		// The row must be final: the board is written from the line, and the row in memory is what JSON gives back.
		add(row) {
			const buffer = Buffer.from(JSON.stringify(row) + "\n", "utf8");
			let done = 0;
			while (done < buffer.length) done += fs.writeSync(fd, buffer, done, buffer.length - done, end + done);
			const i = spans.push([end, buffer.length - 1]) - 1;
			end += buffer.length;
			const slim = {};
			for (const [key, value] of Object.entries(row)) {
				if (detail.includes(key) && value != null) Object.defineProperty(slim, key, { get: () => full(i)[key], enumerable: true, configurable: true });
				else slim[key] = value;
			}
			Object.defineProperty(slim, span, { value: i });
			rows.push(slim);
			return slim;
		},
		// JSON.stringify(report) + "\n" with report.rows taken from the file, byte for byte, without the whole text in memory.
		write(target, report) {
			const marker = "\u0001rows-" + randomUUID();
			const text = JSON.stringify({ ...report, rows: marker });
			const at = text.indexOf(JSON.stringify(marker));
			if (at < 0 || !report.rows.every(r => Number.isInteger(r?.[span]))) throw new Error("scoreboard rows must come from this row file");
			fs.mkdirSync(path.dirname(target), { recursive: true });
			const temp = target + "." + randomUUID() + ".tmp";
			const out = fs.openSync(temp, "wx");
			try {
				const put = data => { const b = Buffer.isBuffer(data) ? data : Buffer.from(data, "utf8"); let d = 0; while (d < b.length) d += fs.writeSync(out, b, d, b.length - d); };
				put(text.slice(0, at) + "[");
				report.rows.forEach((r, n) => { if (n) put(","); put(read(r[span])); });
				put("]" + text.slice(at + JSON.stringify(marker).length) + "\n");
			} finally { fs.closeSync(out); }
			fs.renameSync(temp, target);
		},
		close() { fs.closeSync(fd); },
	};
}

// What a row store keeps about each row besides its bytes (rowMemory): { sha256, md, grid, index }, from describe().
export const rowMeta = Symbol.for("ree.physics.rowMeta");

const level3 = { params: { [zlib.constants.ZSTD_c_compressionLevel]: 3, [zlib.constants.ZSTD_c_checksumFlag]: 1 } };
export const compressRow = bytes => zlib.zstdCompressSync(bytes, level3);

// The same store in memory, without the temporary file: each row's bytes are kept zstd-compressed (a full NextGen
// board's 150 MB of rows in about 13 MB), and the in-memory row is what JSON gives back from those bytes (so a row
// read from the score cache and a row scored now are alike). describe(row) is called once per row with the row as
// JSON gives it back and returns what the board's summaries need from its detail (markdown line, grid key, index
// entry), so nothing parses every row again to write them. write() also returns each row's byte span and the file's
// SHA-256 for the scoreboard.index.json sidecar (board-index.mjs).
export function rowMemory(describe = () => ({})) {
	const frames = [];
	let lastIndex = -1, last = null;
	const bytesOf = i => zlib.zstdDecompressSync(frames[i]);
	const full = i => {
		if (lastIndex !== i) { last = JSON.parse(bytesOf(i).toString("utf8")); lastIndex = i; }
		return last;
	};
	const rows = [];
	// meta.keys: the row's keys in order; meta.detail: its detail keys that hold a value (read back from the bytes).
	const slimOf = (fields, i, meta) => {
		const slim = {};
		for (const key of meta.keys) {
			if (meta.detail.includes(key)) Object.defineProperty(slim, key, { get: () => full(i)[key], enumerable: true, configurable: true });
			else slim[key] = fields[key];
		}
		Object.defineProperty(slim, span, { value: i });
		Object.defineProperty(slim, rowMeta, { value: meta });
		// (regressions.mjs compares a row's birth-phase groups: worked out already in its index entry)
		if (meta.index?.groups) Object.defineProperty(slim, Symbol.for("ree.physics.rowGroups"), { value: meta.index.groups });
		rows.push(slim);
		return slim;
	};
	// A row's parts as addStored() takes them, without adding it.
	const prepare = row => {
		const bytes = Buffer.from(JSON.stringify(row), "utf8");
		const parsed = JSON.parse(bytes.toString("utf8"));
		const meta = { sha256: createHash("sha256").update(bytes).digest("hex"), keys: Object.keys(parsed), detail: detail.filter(k => parsed[k] != null), ...describe(parsed) };
		return { frame: compressRow(bytes), meta, fields: parsed };
	};
	return {
		rows,
		prepare(row) {
			const { frame, meta, fields } = prepare(row);
			return { frame, meta, fields: Object.fromEntries(meta.keys.filter(k => !meta.detail.includes(k)).map(k => [k, fields[k]])) };
		},
		// A finished row; returns the in-memory row.
		add(row) {
			const { frame, meta, fields } = prepare(row);
			const i = frames.push(frame) - 1;
			lastIndex = i; last = fields;
			return slimOf(fields, i, meta);
		},
		// A row stored earlier (stored(row) gave its parts): its compressed bytes, its meta and its other fields as JSON
		// gave them back. The bytes are not decompressed until the board is written.
		addStored(frame, meta, fields) {
			return slimOf(fields, frames.push(frame) - 1, meta);
		},
		// What a score cache keeps to add this row again with addStored().
		stored(row) {
			const meta = row[rowMeta];
			return { frame: frames[row[span]], meta, fields: Object.fromEntries(meta.keys.filter(k => !meta.detail.includes(k)).map(k => [k, row[k]])) };
		},
		write(target, report) {
			const marker = "\u0001rows-" + randomUUID();
			const text = JSON.stringify({ ...report, rows: marker });
			const at = text.indexOf(JSON.stringify(marker));
			if (at < 0 || !report.rows.every(r => Number.isInteger(r?.[span]))) throw new Error("scoreboard rows must come from this row store");
			fs.mkdirSync(path.dirname(target), { recursive: true });
			const temp = target + "." + randomUUID() + ".tmp";
			const out = fs.openSync(temp, "wx");
			const hash = createHash("sha256"), spans = [];
			let offset = 0, pending = [], pendingBytes = 0;
			const flush = () => {
				if (!pendingBytes) return;
				const b = pending.length === 1 ? pending[0] : Buffer.concat(pending, pendingBytes);
				let d = 0;
				while (d < b.length) d += fs.writeSync(out, b, d, b.length - d);
				pending = []; pendingBytes = 0;
			};
			// (writes go out in blocks of about 4 MB)
			const put = data => {
				const b = Buffer.isBuffer(data) ? data : Buffer.from(data, "utf8");
				hash.update(b); offset += b.length;
				pending.push(b); pendingBytes += b.length;
				if (pendingBytes >= 4 << 20) flush();
			};
			try {
				put(text.slice(0, at) + "[");
				report.rows.forEach((r, n) => {
					if (n) put(",");
					const b = bytesOf(r[span]);
					spans.push([offset, b.length]);
					put(b);
				});
				put("]" + text.slice(at + JSON.stringify(marker).length) + "\n");
				flush();
			} finally { fs.closeSync(out); }
			fs.renameSync(temp, target);
			return { sha256: hash.digest("hex"), size: offset, spans };
		},
		close() {},
	};
}
