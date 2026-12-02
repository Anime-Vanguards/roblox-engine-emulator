import { brotliCompressSync, brotliDecompressSync, constants } from "node:zlib";

const codecOptions = { params: { [constants.BROTLI_PARAM_QUALITY]: 5 } };
const maxBytes = 256 * 1024 * 1024;
const numeric = v => Number.isFinite(v) || (Array.isArray(v) && v.length === 2 && Number.isFinite(v[0]) && Number.isSafeInteger(v[1]) && v[1] > 0);

function decimalParts(f) {
	const [digits, exponent] = f.toExponential(8).split("e");
	return [Number(digits.replace(".", "")), Number(exponent) - 8];
}
const decimal = (coefficient, exponent) => Number(coefficient + "e" + exponent);

// Each metadata entry gives an index relative to the preceding entry in that list.
function sparse() {
	let previous = 0;
	const list = [];
	return { list, add(index, value) { list.push([index - previous, value]); previous = index; } };
}

const zigzag = value => ((value << 1) ^ (value >> 31)) >>> 0;
const unzigzag = value => (value >>> 1) ^ -(value & 1);
const bitCost = word => word ? 32 - Math.clz32(word) : 0;

export function packColumns(source, compact = false) {
	const columns = [], lengths = [], words = [];
	const predictors = [];
	const repeats = sparse(), corrections = sparse(), exceptions = sparse();
	const float = new Float32Array(1), bits = new Uint32Array(float.buffer);
	for (const column of source) {
		if (!Array.isArray(column) || !column.every(numeric)) { columns.push(column); continue; }
		columns.push(null);
		lengths.push(column.length);
		const start = words.length;
		let previous = 0;
		for (const entry of column) {
			const index = words.length, value = Array.isArray(entry) ? entry[0] : entry;
			if (Array.isArray(entry)) repeats.add(index, entry[1]);
			float[0] = value;
			const f = float[0];
			if (!Number.isFinite(f)) float[0] = 0;
			words.push((bits[0] - previous) >>> 0);
			previous = bits[0];
			const rounded = roundPrec9(f, bits[0], 0);
			if (rounded === value) continue;
			// A quaternion is calculated in Luau before %.9g formatting. Carry its exact
			// decimal residual when a bare float32 would change the recorded observation.
			if (Number.isFinite(f) && f !== 0) {
				const [coefficient, exponent] = decimalParts(f);
				const change = Math.round((value - rounded) / 10 ** exponent);
				if (Math.abs(change) < 128 && decimal(coefficient + change, exponent) === value) {
					corrections.add(index, change); continue;
				}
			}
			exceptions.add(index, value);
		}
		if (compact) {
			// Compare previous-word XOR, signed first difference and signed second
			// difference locally. The latter is often zero on constant-velocity runs.
			const costs = [0, 0, 0];
			let last = 0, delta = 0;
			for (let i = start; i < words.length; i++) {
				const step = words[i], cur = (last + step) >>> 0;
				costs[0] += bitCost(cur ^ last);
				costs[1] += bitCost(zigzag(step));
				costs[2] += bitCost(zigzag(step - delta));
				last = cur; delta = step;
			}
			const mode = costs.indexOf(Math.min(...costs));
			predictors.push(mode);
			last = 0; delta = 0;
			for (let i = start; i < words.length; i++) {
				const step = words[i], cur = (last + step) >>> 0;
				words[i] = mode === 0 ? (cur ^ last) >>> 0 : zigzag(mode === 1 ? step : step - delta);
				last = cur; delta = step;
			}
		}
	}
	if (!words.length) return null;
	const size = words.length, planes = Buffer.allocUnsafe(size * 4);
	for (let i = 0; i < size; i++) for (let b = 0; b < 4; b++) planes[b * size + i] = words[i] >>> (8 * b);
	const header = Buffer.from(JSON.stringify([lengths, repeats.list, corrections.list, exceptions.list, ...(compact ? [predictors] : [])]) + "\n");
	const options = compact ? { params: { [constants.BROTLI_PARAM_QUALITY]: 11 } } : codecOptions;
	return { columns, floatColumns: brotliCompressSync(Buffer.concat([header, planes]), options).toString("base64") };
}

// Exact powers of 10 in IEEE-754 float64 (5^k < 2^53 for 0 <= k <= 22), plus a 256-entry
// table of floor(log10(2^(biased - 127))) for float32 exponents. Together they compute
// Number(f32.toPrecision(9)) and decimal corrections in pure arithmetic with zero string
// allocations for normal values, falling back to toPrecision/toExponential at ties/extremes.
const POW10_POS = Array.from({ length: 23 }, (_, i) => Number("1e" + i));
const LOG10_2 = Math.log10(2);
const EXP_LO = new Int32Array(256);
for (let b = 1; b < 255; b++) EXP_LO[b] = Math.floor((b - 127) * LOG10_2);

function roundPrec9(f, u32, delta) {
	if (f === 0 && delta === 0) return f;
	const neg = (u32 & 0x80000000) !== 0;
	const ax = neg ? -f : f;
	const biased = (u32 >>> 23) & 0xff;
	if (biased > 0 && biased < 255) {
		let exp10 = EXP_LO[biased];
		if (exp10 >= -13 && exp10 <= 21) {
			const nextExp = exp10 + 1;
			const thresh = nextExp >= 0 ? POW10_POS[nextExp] : 1 / POW10_POS[-nextExp];
			if (ax >= thresh) exp10 = nextExp;
			const shift = 8 - exp10;
			if (shift >= 0 && shift <= 22) {
				const p = POW10_POS[shift];
				const y = ax * p;
				const r = Math.round(y);
				const diff = y - r;
				if (diff > -0.4999 && diff < 0.4999 && r < 1_000_000_000) {
					return ((neg ? -r : r) + delta) / p;
				}
			} else if (shift < 0 && -shift <= 22) {
				const p = POW10_POS[-shift];
				const y = ax / p;
				const r = Math.round(y);
				const diff = y - r;
				if (diff > -0.4999 && diff < 0.4999 && r < 1_000_000_000) {
					return ((neg ? -r : r) + delta) * p;
				}
			}
		}
	}
	if (delta === 0) return Number(f.toPrecision(9));
	const [coefficient, exponent] = decimalParts(f);
	return decimal(coefficient + delta, exponent);
}

function unpackSparse(entries, limit, accepts) {
	if (!Array.isArray(entries)) throw new Error("invalid numeric truth metadata");
	const n = entries.length;
	const idxs = new Int32Array(n);
	const vals = new Array(n);
	let index = 0;
	for (let k = 0; k < n; k++) {
		const entry = entries[k];
		if (!Array.isArray(entry) || entry.length !== 2) throw new Error("invalid numeric truth entry");
		const step = entry[0], value = entry[1];
		if (!Number.isSafeInteger(step) || step < 0 || (!step && k > 0) || !accepts(value)) throw new Error("invalid numeric truth entry");
		index += step;
		if (index >= limit) throw new Error("numeric truth entry outside its column");
		idxs[k] = index;
		vals[k] = value;
	}
	return { idxs, vals, len: n };
}

const _unpackFloat = new Float32Array(1);
const _unpackBits = new Uint32Array(_unpackFloat.buffer);

export function unpackColumns(columns, encoded) {
	const blob = brotliDecompressSync(Buffer.from(encoded, "base64"), { maxOutputLength: maxBytes });
	const boundary = blob.indexOf(10);
	if (boundary < 0) throw new Error("missing numeric truth header");
	const [lengths, repeated, corrected, exceptional, predictors] = JSON.parse(blob.subarray(0, boundary).toString());
	const planes = blob.subarray(boundary + 1), size = planes.length / 4;
	let nullCount = 0;
	for (let i = 0; i < columns.length; i++) if (columns[i] === null) nullCount++;
	if (!Array.isArray(lengths) || lengths.length !== nullCount) throw new Error("invalid compressed numeric truth columns");
	let totalLen = 0;
	for (let i = 0; i < lengths.length; i++) {
		const n = lengths[i];
		if (!Number.isSafeInteger(n) || n < 0) throw new Error("invalid compressed numeric truth columns");
		totalLen += n;
	}
	if (totalLen !== size) throw new Error("invalid compressed numeric truth columns");
	if (predictors) {
		if (!Array.isArray(predictors) || predictors.length !== lengths.length) throw new Error("invalid numeric column predictor");
		for (let i = 0; i < predictors.length; i++) {
			const p = predictors[i];
			if (p !== 0 && p !== 1 && p !== 2) throw new Error("invalid numeric column predictor");
		}
	}
	const rep = unpackSparse(repeated, size, n => Number.isSafeInteger(n) && n > 0);
	const cor = unpackSparse(corrected, size, n => Number.isSafeInteger(n) && Math.abs(n) < 128);
	const exc = unpackSparse(exceptional, size, Number.isFinite);
	let rPos = 0, cPos = 0, ePos = 0;
	let rNext = rep.len ? rep.idxs[0] : -1;
	let cNext = cor.len ? cor.idxs[0] : -1;
	let eNext = exc.len ? exc.idxs[0] : -1;
	const float = _unpackFloat, bits = _unpackBits;
	let next = 0, index = 0;
	const s2 = size * 2, s3 = size * 3;
	const out = new Array(columns.length);
	for (let c = 0; c < columns.length; c++) {
		const column = columns[c];
		if (column !== null) { out[c] = column; continue; }
		const mode = predictors ? predictors[next] : -1;
		const len = lengths[next++];
		const values = new Array(len);
		const colEnd = index + len;
		let previous = 0, delta = 0;
		const plain = (eNext < 0 || eNext >= colEnd) && (cNext < 0 || cNext >= colEnd) && (rNext < 0 || rNext >= colEnd);
		if (plain) {
			if (mode === 0) {
				for (let i = 0; i < len; i++, index++) {
					const change = planes[index] | planes[size + index] << 8 | planes[s2 + index] << 16 | planes[s3 + index] << 24;
					const cur = (previous ^ change) >>> 0;
					bits[0] = cur; previous = cur;
					const value = roundPrec9(float[0], cur, 0);
					if (!Number.isFinite(value)) throw new Error("invalid numeric truth value");
					values[i] = value;
				}
			} else if (mode === 1) {
				for (let i = 0; i < len; i++, index++) {
					const change = planes[index] | planes[size + index] << 8 | planes[s2 + index] << 16 | planes[s3 + index] << 24;
					const cur = (previous + ((change >>> 1) ^ -(change & 1))) >>> 0;
					bits[0] = cur; previous = cur;
					const value = roundPrec9(float[0], cur, 0);
					if (!Number.isFinite(value)) throw new Error("invalid numeric truth value");
					values[i] = value;
				}
			} else if (mode === 2) {
				for (let i = 0; i < len; i++, index++) {
					const change = planes[index] | planes[size + index] << 8 | planes[s2 + index] << 16 | planes[s3 + index] << 24;
					const step = (((change >>> 1) ^ -(change & 1)) + delta) >>> 0;
					const cur = (previous + step) >>> 0;
					delta = step; bits[0] = cur; previous = cur;
					const value = roundPrec9(float[0], cur, 0);
					if (!Number.isFinite(value)) throw new Error("invalid numeric truth value");
					values[i] = value;
				}
			} else {
				for (let i = 0; i < len; i++, index++) {
					const change = planes[index] | planes[size + index] << 8 | planes[s2 + index] << 16 | planes[s3 + index] << 24;
					const cur = (previous + change) >>> 0;
					bits[0] = cur; previous = cur;
					const value = roundPrec9(float[0], cur, 0);
					if (!Number.isFinite(value)) throw new Error("invalid numeric truth value");
					values[i] = value;
				}
			}
		} else {
			for (let i = 0; i < len; i++, index++) {
				const change = planes[index] | planes[size + index] << 8 | planes[s2 + index] << 16 | planes[s3 + index] << 24;
				const cur = mode === 0 ? (previous ^ change) >>> 0 :
					(previous + (mode < 0 ? change : unzigzag(change)) + (mode === 2 ? delta : 0)) >>> 0;
				delta = (cur - previous) >>> 0;
				bits[0] = cur;
				previous = cur;
				let value;
				if (index === eNext) {
					value = exc.vals[ePos++];
					eNext = ePos < exc.len ? exc.idxs[ePos] : -1;
				} else if (index === cNext) {
					const cd = cor.vals[cPos++];
					cNext = cPos < cor.len ? cor.idxs[cPos] : -1;
					value = roundPrec9(float[0], cur, cd);
				} else {
					value = roundPrec9(float[0], cur, 0);
				}
				if (!Number.isFinite(value)) throw new Error("invalid numeric truth value");
				if (index === rNext) {
					values[i] = [value, rep.vals[rPos++]];
					rNext = rPos < rep.len ? rep.idxs[rPos] : -1;
				} else {
					values[i] = value;
				}
			}
		}
		out[c] = values;
	}
	return out;
}
