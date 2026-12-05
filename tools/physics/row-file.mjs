// A full NextGen board's rows hold about 150 MB of JSON, most of it per-side detail (sides, clocks), and well over 1 GB
// as objects. The scorer appends each finished row to a JSONL file and keeps only the rest of its fields in memory;
// `sides` and `clocks` are read back from the file when something asks for them (the last row read stays parsed).
import fs from "node:fs";
import path from "node:path";
import { randomUUID } from "node:crypto";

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
