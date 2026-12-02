import { brotliCompressSync, brotliDecompressSync, constants } from "node:zlib";

const highQuality = { params: { [constants.BROTLI_PARAM_QUALITY]: 11 } };
const maxOutputLength = 256 * 1024 * 1024;
const numberList = /^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?(?:[ ,\t]+[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)*$/;
const pack = value => brotliCompressSync(Buffer.from(JSON.stringify(value)), highQuality).toString("base64");
const unpack = text => JSON.parse(brotliDecompressSync(Buffer.from(text, "base64"), { maxOutputLength }));

// Keep labels and textual observations visible in the fixture. The compressed table
// contains indices, frame deltas and exact numeric strings, including their formatting.
export function packRecords(traces) {
	const ids = new Map(), strings = [];
	function textId(text) {
		if (!ids.has(text)) { ids.set(text, strings.length); strings.push(text); }
		return ids.get(text);
	}
	function observations(groups) {
		return groups.map(([label, events]) => {
			let last = 0;
			const rows = [textId(label)];
			for (const { frame, value } of events) {
				rows.push(frame - last, numberList.test(value) ? value : textId(value));
				last = frame;
			}
			return rows;
		});
	}
	const table = traces.map(t => [t.items.map(([label, kind, start, spans]) => [textId(label), textId(kind), start, spans]),
		observations(t.events), observations(t.notes)]);
	return { strings, records: pack(table) };
}

export function unpackRecords(strings, records) {
	if (!Array.isArray(strings) || !strings.every(s => typeof s === "string")) throw new Error("invalid trace string table");
	function textAt(i) {
		if (!Number.isSafeInteger(i) || i < 0 || i >= strings.length) throw new Error("trace string index out of bounds");
		return strings[i];
	}
	function observations(groups) {
		return groups.map(row => {
			if (row.length % 2 !== 1) throw new Error("incomplete trace observation");
			const events = [];
			let frame = 0;
			for (let i = 1; i < row.length; i += 2) {
				if (!Number.isSafeInteger(row[i])) throw new Error("invalid trace frame");
				frame += row[i];
				const v = row[i+1];
				events.push({ frame, value: typeof v === "string" ? v : textAt(v) });
			}
			return [textAt(row[0]), events];
		});
	}
	return unpack(records).map(([items, events, notes]) => ({
		items: items.map(([name, kind, start, spans]) => [textAt(name), textAt(kind), start, spans]),
		events: observations(events), notes: observations(notes),
	}));
}
