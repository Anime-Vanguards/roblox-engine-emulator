import { close32, rotationExcess, precisionOnGrid } from "./precision.mjs";
import { endpointDistribution, rangeDistribution } from "./outcome-distribution.mjs";
import { eventTimeGrade, possibleBoundaryPairs, prepareTimeComparison } from "./time-alignment.mjs";

// Parse every transmitted record before comparing or publishing a take. The footer catches a
// truncated transport even when the last surviving frame happens to contain a complete row.
// Dense Float64Array backing avoids per-frame array/Map allocations during compare() while
// lazily materializing `.rows` Map on demand so callers and tests observe identical shapes.
const numberRe = /^[-+]?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?$/i;
const unescapeRe = /%([a-f\d]{2})/gi;
const unescapeStr = str => (str.indexOf("%") < 0 ? str : str.replace(unescapeRe, (_, hex) => String.fromCharCode(parseInt(hex, 16))));

function isValidFiniteToken(s, start, end) {
	if (start >= end) return false;
	let i = start;
	let c = s.charCodeAt(i);
	if (c === 43 || c === 45) {
		i++;
		if (i >= end) return false;
		c = s.charCodeAt(i);
	}
	let digits = 0;
	while (i < end && c >= 48 && c <= 57) {
		digits++;
		i++;
		c = i < end ? s.charCodeAt(i) : 0;
	}
	if (i < end && c === 46) {
		i++;
		c = i < end ? s.charCodeAt(i) : 0;
		while (i < end && c >= 48 && c <= 57) {
			digits++;
			i++;
			c = i < end ? s.charCodeAt(i) : 0;
		}
	}
	if (digits === 0) return false;
	if (i < end && (c === 101 || c === 69)) {
		i++;
		if (i >= end) return false;
		c = s.charCodeAt(i);
		if (c === 43 || c === 45) {
			i++;
			if (i >= end) return false;
			c = s.charCodeAt(i);
		}
		let expDigits = 0;
		while (i < end && c >= 48 && c <= 57) {
			expDigits++;
			i++;
			c = i < end ? s.charCodeAt(i) : 0;
		}
		if (expDigits === 0) return false;
	}
	return i === end;
}

function finite(s) {
	if (!isValidFiniteToken(s, 0, s.length)) throw new Error(`invalid finite number ${s}`);
	const n = Number(s);
	if (!Number.isFinite(n)) throw new Error(`invalid finite number ${s}`);
	return n;
}

export function checkCadence(dt, wall, frames) {
	if (!Array.isArray(dt) || !Array.isArray(wall) || dt.length !== frames || wall.length !== frames)
		throw new Error(`expected ${frames} PostSimulation deltas and elapsed intervals`);
	let slow = null;
	for (const [i, step] of dt.entries()) {
		const elapsed = wall[i];
		if (!Number.isFinite(step) || step <= 0 || !Number.isFinite(elapsed) || elapsed < 0 || (i > 0 && elapsed === 0))
			throw new Error(`invalid PostSimulation cadence at frame ${i + 1}`);
		if (!slow && (step > 1 / 30 + 1e-7 || elapsed > 0.0500001)) slow = { frame: i + 1, step, elapsed };
	}
	return { dt, wall, slow };
}

export function frameCadence(text, frames) {
	const dt = [], wall = [];
	for (const pair of typeof text === "string" && text.length ? text.split(" ") : []) {
		const values = pair.split(",");
		if (values.length !== 2) throw new Error("invalid PostSimulation cadence record");
		dt.push(finite(values[0]));
		wall.push(finite(values[1]));
	}
	return checkCadence(dt, wall, frames);
}

// Exact powers of 10 in IEEE-754 float64 (5^k < 2^53 for k <= 22, so intVal / POW10[frac] is single-rounded bit-exact).
const POW10 = [
	1, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11,
	1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22,
];

function parseFiniteSlice(line, start, end) {
	if (start >= end) throw new Error(`invalid finite number ${line.slice(start, end)}`);
	let i = start;
	let c = line.charCodeAt(i);
	let neg = false;
	if (c === 45) { neg = true; i++; }
	else if (c === 43) { i++; }
	if (i >= end) throw new Error(`invalid finite number ${line.slice(start, end)}`);
	let val = 0;
	let digits = 0;
	let frac = 0;
	let sawDot = false;
	while (i < end) {
		c = line.charCodeAt(i);
		if (c >= 48 && c <= 57) {
			val = val * 10 + (c - 48);
			digits++;
			if (sawDot) frac++;
			i++;
		} else if (c === 46 && !sawDot) {
			sawDot = true;
			i++;
		} else {
			if (!isValidFiniteToken(line, start, end)) throw new Error(`invalid finite number ${line.slice(start, end)}`);
			const n = Number(line.slice(start, end));
			if (!Number.isFinite(n)) throw new Error(`invalid finite number ${line.slice(start, end)}`);
			return n;
		}
	}
	if (digits === 0) throw new Error(`invalid finite number ${line.slice(start, end)}`);
	if (digits <= 15 && frac <= 22) {
		const res = frac === 0 ? val : val / POW10[frac];
		return neg ? -res : res;
	}
	const n = Number(line.slice(start, end));
	if (!Number.isFinite(n)) throw new Error(`invalid finite number ${line.slice(start, end)}`);
	return n;
}

function parseUintSlice(line, start, end) {
	if (start >= end) return -1;
	let v = 0;
	for (let i = start; i < end; i++) {
		const d = line.charCodeAt(i) - 48;
		if (d < 0 || d > 9) return -1;
		v = v * 10 + d;
	}
	return Number.isSafeInteger(v) ? v : -1;
}

// Dense typed-array backing keyed off plain { kind, rows } item objects so assert.deepEqual sees
// the exact plain-object prototype and keys while compare() stays allocation-free.
const FAST_BACKING = new WeakMap();

export function createFastItem(kind, frames, first) {
	return makeFastItem(kind, frames, first);
}

function makeFastItem(kind, frames, first) {
	const backing = {
		kind,
		frames,
		first,
		count: 0,
		rowsCache: null,
		f64: kind === "f" ? new Float64Array((frames + 1) * 13) : null,
		state: new Uint8Array(frames + 1), // 0=absent, 1=gone(null), 2=present
		hRows: kind === "f" ? null : new Array(frames + 1),
	};
	const item = { kind };
	Object.defineProperty(item, "rows", {
		enumerable: true,
		configurable: true,
		get() {
			if (backing.rowsCache) return backing.rowsCache;
			const map = new Map();
			const { state, first: start, count, f64, hRows } = backing;
			const end = start + count;
			if (kind === "f") {
				for (let f = start; f < end; f++) {
					const st = state[f];
					if (st === 1) map.set(f, null);
					else if (st === 2) {
						const b = f * 13;
						map.set(f, [
							f64[b], f64[b + 1], f64[b + 2], f64[b + 3], f64[b + 4], f64[b + 5], f64[b + 6],
							f64[b + 7], f64[b + 8], f64[b + 9], f64[b + 10], f64[b + 11], f64[b + 12],
						]);
					}
				}
			} else {
				for (let f = start; f < end; f++) {
					const st = state[f];
					if (st === 1) map.set(f, null);
					else if (st === 2) map.set(f, hRows[f]);
				}
			}
			backing.rowsCache = map;
			return map;
		},
	});
	FAST_BACKING.set(item, backing);
	return { item, backing };
}

// A copy of `trace` whose body samples of the labels in `mask` (label -> Set of frames) are `source`'s at those frames,
// where both have one. remote-band.mjs takes a loopback side's remote view out of the exact comparison this way: r-engine
// and every take carry the same values there, so no comparison (time-aligned, bit-for-bit or between takes) sees them.
export function withSamplesFrom(trace, source, mask, frames) {
	if (!mask?.size) return trace;
	const items = new Map(trace.items);
	for (const [label, set] of mask) {
		const item = trace.items.get(label), from = source.items.get(label);
		if (item?.kind !== "f" || from?.kind !== "f") continue;
		const a = ensureBacking(item, frames), b = ensureBacking(from, frames);
		const { item: copy, backing } = createFastItem("f", frames, a.first);
		backing.f64.set(a.f64);
		backing.state.set(a.state);
		backing.count = a.count;
		for (const f of set) {
			if (f < 0 || f > frames || a.state[f] !== 2 || b.state[f] !== 2) continue;
			backing.f64.set(b.f64.subarray(f * 13, f * 13 + 13), f * 13);
		}
		if (item.uncertain) copy.uncertain = item.uncertain;
		items.set(label, copy);
	}
	return { ...trace, items };
}

function ensureBacking(item, frames) {
	if (!item) return null;
	const existing = FAST_BACKING.get(item);
	if (existing && existing.frames >= frames) return existing;
	const rows = item.rows;
	let first = frames + 1;
	for (const f of rows.keys()) { if (f < first) first = f; }
	if (first > frames) first = 0;
	const backing = {
		kind: item.kind,
		frames,
		first,
		count: 0,
		rowsCache: rows,
		f64: item.kind === "f" ? new Float64Array((frames + 1) * 13) : null,
		state: new Uint8Array(frames + 1),
		hRows: item.kind === "f" ? null : new Array(frames + 1),
	};
	if (item.kind === "f") {
		const f64 = backing.f64;
		for (const [f, row] of rows) {
			if (f < 0 || f > frames) continue;
			if (row === null) {
				backing.state[f] = 1;
			} else {
				const b = f * 13;
				for (let k = 0; k < 13; k++) f64[b + k] = row[k];
				backing.state[f] = 2;
			}
			backing.count++;
		}
	} else {
		for (const [f, row] of rows) {
			if (f < 0 || f > frames) continue;
			if (row === null) backing.state[f] = 1;
			else { backing.hRows[f] = row; backing.state[f] = 2; }
			backing.count++;
		}
	}
	FAST_BACKING.set(item, backing);
	return backing;
}

function rowToArray(backing, f) {
	if (!backing) return undefined;
	const st = backing.state[f];
	if (st === 0) return undefined;
	if (st === 1) return null;
	if (backing.kind === "f") {
		const f64 = backing.f64;
		const b = f * 13;
		return [
			f64[b], f64[b + 1], f64[b + 2], f64[b + 3], f64[b + 4], f64[b + 5], f64[b + 6],
			f64[b + 7], f64[b + 8], f64[b + 9], f64[b + 10], f64[b + 11], f64[b + 12],
		];
	}
	return backing.hRows[f];
}

// Bit-for-bit Math.hypot(a,b,c) / Math.hypot(a,b,c,d) without V8's varargs array allocation.
function hypot3(a, b, c) {
	if (a === 0) {
		if (b === 0) return c < 0 ? -c : c;
		if (c === 0) return b < 0 ? -b : b;
	} else if (b === 0 && c === 0) {
		return a < 0 ? -a : a;
	}
	const x = a < 0 ? -a : a, y = b < 0 ? -b : b, z = c < 0 ? -c : c;
	let max = x > y ? x : y;
	if (z > max) max = z;
	if (max === 0) return 0;
	if (!Number.isFinite(max)) return Math.hypot(a, b, c);
	let sum = 0, comp = 0, n = x / max, summand = n * n - comp, pre = sum + summand;
	comp = pre - sum - summand; sum = pre;
	n = y / max; summand = n * n - comp; pre = sum + summand;
	comp = pre - sum - summand; sum = pre;
	n = z / max; summand = n * n - comp; pre = sum + summand;
	return Math.sqrt(pre) * max;
}

function hypot4(a, b, c, d) {
	const x = a < 0 ? -a : a, y = b < 0 ? -b : b, z = c < 0 ? -c : c, w = d < 0 ? -d : d;
	let max = x > y ? x : y;
	if (z > max) max = z;
	if (w > max) max = w;
	if (max === 0) return 0;
	if (!Number.isFinite(max)) return Math.hypot(a, b, c, d);
	let sum = 0, comp = 0, n = x / max, summand = n * n - comp, pre = sum + summand;
	comp = pre - sum - summand; sum = pre;
	n = y / max; summand = n * n - comp; pre = sum + summand;
	comp = pre - sum - summand; sum = pre;
	n = z / max; summand = n * n - comp; pre = sum + summand;
	comp = pre - sum - summand; sum = pre;
	n = w / max; summand = n * n - comp; pre = sum + summand;
	return Math.sqrt(pre) * max;
}

export function parseTrace(input, frames, perfFrom = 1, linePrefix = null) {
	const items = new Map(), backings = new Map(), events = new Map(), notes = new Map(), samples = [];
	const tagCache = new Map();
	let lastRawTag = "", lastTagEntry = null;
	let count = 0, end, timing;
	const chunks = Array.isArray(input) ? (input.length ? input : [""]) : [input];
	const prefixLen = linePrefix ? linePrefix.length : 0;
	for (let ci = 0; ci < chunks.length; ci++) {
		const text = chunks[ci];
		const len = text.length;
		let pos = 0;
		while (pos <= len) {
			let nl = text.indexOf("\n", pos);
			if (nl < 0) nl = len;
			let lineStart = pos;
			if (prefixLen > 0) {
				if (nl - lineStart < prefixLen || !text.startsWith(linePrefix, lineStart)) {
					pos = nl + 1;
					continue;
				}
				lineStart += prefixLen;
			}
			const lineLen = nl - lineStart;
			const c0 = lineLen > 0 ? text.charCodeAt(lineStart) : -1;

			if (c0 === 80 && lineLen >= 7 && text.charCodeAt(lineStart + 1) === 72 && text.charCodeAt(lineStart + 2) === 45) {
				const line = text.slice(lineStart, nl);
				if (line.startsWith("PH-END ")) {
					if (end !== undefined) throw new Error("invalid trace footer");
					const parsedEnd = parseUintSlice(line, 7, line.length);
					if (parsedEnd < 0) throw new Error("invalid trace footer");
					end = parsedEnd;
					pos = nl + 1;
					continue;
				}
				if (line.startsWith("PH-TIME ")) {
					const fields = line.slice(8).split(" ").map(finite);
					if (timing || fields.length !== 3 || fields[0] < 0 || !(fields[1] > 0) || fields[2] !== frames - perfFrom + 1) throw new Error("incomplete timing");
					timing = { wall: fields[0], simulated: fields[1], frames: fields[2], from: perfFrom };
					pos = nl + 1;
					continue;
				}
				if (end !== undefined) throw new Error("trace data follows its footer");
				count++;
				if (line.startsWith("PH-PERF ")) {
					const fields = line.slice(8).split(" ");
					if (Number(fields[0]) !== samples.length + perfFrom || !(fields.length === 7 || (fields.length === 4 && fields[3] === "unavailable"))) throw new Error("invalid performance frame");
					samples.push(fields.filter(x => x !== "unavailable").map(finite));
					pos = nl + 1;
					continue;
				}
				throw new Error(`invalid trace line: ${line.slice(0, 100)}`);
			}

			if (end !== undefined) throw new Error("trace data follows its footer");
			count++;

			if (c0 !== 102 && c0 !== 104 && c0 !== 101 && c0 !== 110) {
				throw new Error(`invalid trace line: ${text.slice(lineStart, Math.min(nl, lineStart + 100))}`);
			}
			const sp1 = text.indexOf(" ", lineStart + 1);
			if (sp1 < 0 || sp1 >= nl || sp1 === lineStart + 1) {
				throw new Error(`invalid trace line: ${text.slice(lineStart, Math.min(nl, lineStart + 100))}`);
			}
			const frame = parseUintSlice(text, lineStart + 1, sp1);
			if (frame < 0) throw new Error(`invalid trace line: ${text.slice(lineStart, Math.min(nl, lineStart + 100))}`);
			const sp2 = text.indexOf(" ", sp1 + 1);
			if (sp2 < 0 || sp2 >= nl || sp2 === sp1 + 1) {
				throw new Error(`invalid trace line: ${text.slice(lineStart, Math.min(nl, lineStart + 100))}`);
			}
			const tagStart = sp1 + 1;
			const tagLen = sp2 - tagStart;
			let tagEntry;
			if (lastTagEntry !== null && tagLen === lastRawTag.length && text.startsWith(lastRawTag, tagStart)) {
				tagEntry = lastTagEntry;
			} else {
				for (let i = tagStart; i < sp2; i++) {
					if (text.charCodeAt(i) <= 32) throw new Error(`invalid trace line: ${text.slice(lineStart, Math.min(nl, lineStart + 100))}`);
				}
				const rawTag = text.slice(tagStart, sp2);
				tagEntry = tagCache.get(rawTag);
				if (tagEntry === undefined) {
					const label = unescapeStr(rawTag);
					tagEntry = { label, backing: backings.get(label) ?? null };
					tagCache.set(rawTag, tagEntry);
				}
				lastRawTag = rawTag;
				lastTagEntry = tagEntry;
			}
			const label = tagEntry.label;
			if (frame > frames) throw new Error(`outside scenario: ${text.slice(lineStart, nl)}`);

			const bodyStart = sp2 + 1;
			if (c0 === 101 || c0 === 110) {
				const value = unescapeStr(text.slice(bodyStart, nl));
				const group = c0 === 101 ? events : notes;
				let list = group.get(label);
				if (!list) { list = []; group.set(label, list); }
				list.push({ frame, value });
				pos = nl + 1;
				continue;
			}

			const kind = c0 === 102 ? "f" : "h";
			let backing = tagEntry.backing;
			if (backing === null) {
				backing = backings.get(label) ?? null;
				if (backing === null) {
					const created = makeFastItem(kind, frames, frame);
					items.set(label, created.item);
					backing = created.backing;
					backings.set(label, backing);
				}
				tagEntry.backing = backing;
			} else {
				if (backing.kind !== kind || backing.state[frame] !== 0) throw new Error(`duplicate or ambiguous ${label} at frame ${frame}`);
				if (frame !== backing.first + backing.count) throw new Error(`missing or out-of-order frame for ${label}`);
			}

			const bodyLen = nl - bodyStart;
			if (bodyLen === 4
				&& text.charCodeAt(bodyStart) === 103
				&& text.charCodeAt(bodyStart + 1) === 111
				&& text.charCodeAt(bodyStart + 2) === 110
				&& text.charCodeAt(bodyStart + 3) === 101) {
				backing.state[frame] = 1;
				backing.count++;
			} else if (c0 === 102) {
				const f64 = backing.f64;
				const base = frame * 13;
				let cur = bodyStart;
				for (let k = 0; k < 13; k++) {
					if (cur >= nl) throw new Error(`invalid f sample for ${label} at frame ${frame}`);
					let c = text.charCodeAt(cur);
					if (c === 48 || c === 49) {
						const nextPos = cur + 1;
						if (k < 12) {
							if (nextPos < nl && text.charCodeAt(nextPos) === 32) {
								f64[base + k] = c - 48;
								cur = nextPos + 1;
								continue;
							}
						} else if (nextPos === nl) {
							f64[base + 12] = c - 48;
							cur = nextPos;
							break;
						}
					}
					const tokStart = cur;
					let neg = false;
					if (c === 45) { neg = true; cur++; }
					else if (c === 43) { cur++; }
					let val = 0, digits = 0, frac = 0, sawDot = false, slow = false;
					while (cur < nl) {
						c = text.charCodeAt(cur);
						if (c === 32) break;
						if (c >= 48 && c <= 57) {
							val = val * 10 + (c - 48);
							digits++;
							if (sawDot) frac++;
							cur++;
						} else if (c === 46 && !sawDot) {
							sawDot = true;
							cur++;
						} else {
							slow = true;
							while (cur < nl && text.charCodeAt(cur) !== 32) cur++;
							break;
						}
					}
					if (k < 12) {
						if (cur >= nl) throw new Error(`invalid f sample for ${label} at frame ${frame}`);
					} else if (cur < nl) {
						throw new Error(`invalid f sample for ${label} at frame ${frame}`);
					}
					if (!slow && digits > 0 && digits <= 15 && frac <= 22) {
						const res = frac === 0 ? val : val / POW10[frac];
						f64[base + k] = neg ? -res : res;
					} else {
						f64[base + k] = parseFiniteSlice(text, tokStart, cur);
					}
					cur++;
				}
				const qx = f64[base + 3], qy = f64[base + 4], qz = f64[base + 5], qw = f64[base + 6];
				const q2 = qx * qx + qy * qy + qz * qz + qw * qw;
				if (!(q2 > 0.2500001 && Number.isFinite(q2)) && !(hypot4(qx, qy, qz, qw) > 0.5)) throw new Error("invalid quaternion");
				backing.state[frame] = 2;
				backing.count++;
			} else {
				const fields = text.slice(bodyStart, nl).split(" ");
				if (fields.length === 6 && (fields[5] === "true" || fields[5] === "false")) {
					backing.hRows[frame] = [fields[0], fields[1], finite(fields[2]), finite(fields[3]), finite(fields[4]), fields[5]];
					backing.state[frame] = 2;
					backing.count++;
				} else {
					throw new Error(`invalid h sample for ${label} at frame ${frame}`);
				}
			}
			pos = nl + 1;
		}
	}
	if (count !== end) throw new Error(`incomplete trace: received ${count}, footer ${end ?? "absent"}`);
	if ((timing && samples.length !== timing.frames) || (samples.length && !timing)) throw new Error("incomplete performance trace");
	for (const [label, backing] of backings) {
		if (backing.count !== frames - backing.first + 1) throw new Error(`missing samples for ${label}`);
	}
	if (!items.size && !notes.size && !events.size) throw new Error("scenario emitted no observations");
	return { items, events, notes, timing, samples };
}

const ulpNum = close32;
const ulp = (a, b) => typeof a === "number" && typeof b === "number" && ulpNum(a, b);
const emptyErrors = () => ({ position: null, rotation: null, linear: null, angular: null });
const keys = maps => new Set(maps.flatMap(m => [...m.keys()]));

export const quantities = {
	f: "px py pz qx qy qz qw vx vy vz wx wy wz".split(" "),
	h: ["state", "floor", "moveX", "moveY", "moveZ", "jump"],
};

function dist3(ax, ay, az, bx, by, bz) {
	const dx = ax - bx, dy = ay - by, dz = az - bz;
	if (dx === 0 && dy === 0 && dz === 0) return 0;
	return hypot3(dx, dy, dz);
}

function angle4WithNorms(ax, ay, az, aw, ma, bx, by, bz, bw, mb) {
	const sign = ax * bx + ay * by + az * bz + aw * bw < 0 ? -1 : 1;
	const chord = hypot4(
		ax / ma - sign * bx / mb,
		ay / ma - sign * by / mb,
		az / ma - sign * bz / mb,
		aw / ma - sign * bw / mb
	);
	return 4 * Math.asin(Math.min(1, chord / 2)) * 180 / Math.PI;
}

function angle4(ax, ay, az, aw, bx, by, bz, bw) {
	ax=Math.fround(ax); ay=Math.fround(ay); az=Math.fround(az); aw=Math.fround(aw);
	bx=Math.fround(bx); by=Math.fround(by); bz=Math.fround(bz); bw=Math.fround(bw);
	if (ax === bx && ay === by && az === bz && aw === bw) return 0;
	const ma = hypot4(ax, ay, az, aw);
	const mb = hypot4(bx, by, bz, bw);
	return angle4WithNorms(ax, ay, az, aw, ma, bx, by, bz, bw, mb);
}

const distanceArr = (a, b, i) => dist3(a[i], a[i + 1], a[i + 2], b[i], b[i + 1], b[i + 2]);
const angleArr = (a, b) => angle4(a[3], a[4], a[5], a[6], b[3], b[4], b[5], b[6]);

function widen(target, value) {
	if (value.position != null && (target.position == null || value.position > target.position)) target.position = value.position;
	if (value.rotation != null && (target.rotation == null || value.rotation > target.rotation)) target.rotation = value.rotation;
	if (value.linear != null && (target.linear == null || value.linear > target.linear)) target.linear = value.linear;
	if (value.angular != null && (target.angular == null || value.angular > target.angular)) target.angular = value.angular;
	return target;
}

// 0 = identical within single-precision rounding, 1 = in the observed envelope, 2 = outside it.
function quantity(actual, truth) {
	let allClose = true;
	for (let i = 0; i < truth.length; i++) {
		const v = truth[i];
		if (!(Object.is(actual, v) || actual === v || ulp(actual, v))) { allClose = false; break; }
	}
	if (allClose) return 0;
	if (typeof actual === "number") {
		let lo = Infinity, hi = -Infinity, allNum = true;
		for (let i = 0; i < truth.length; i++) {
			const v = truth[i];
			if (typeof v !== "number") { allNum = false; break; }
			if (v < lo) lo = v;
			if (v > hi) hi = v;
		}
		if (allNum) return (actual >= lo || ulpNum(actual, lo)) && (actual <= hi || ulpNum(actual, hi)) ? 1 : 2;
	}
	return truth.includes(actual) ? 1 : 2;
}

function quantityScalar2(a, v0, v1) {
	if (a === v0 && a === v1) return 0;
	if (ulpNum(a, v0) && ulpNum(a, v1)) return 0;
	const lo = v0 < v1 ? v0 : v1;
	const hi = v0 > v1 ? v0 : v1;
	return (a >= lo || ulpNum(a, lo)) && (a <= hi || ulpNum(a, hi)) ? 1 : 2;
}

function quantityScalarN(a, refs, validIdx, validCount, offset) {
	let allClose = true;
	let lo = Infinity, hi = -Infinity;
	for (let k = 0; k < validCount; k++) {
		const v = refs[validIdx[k]].f64[offset];
		if (v < lo) lo = v;
		if (v > hi) hi = v;
		if (allClose && !ulpNum(a, v)) allClose = false;
	}
	if (allClose) return 0;
	return (a >= lo || ulpNum(a, lo)) && (a <= hi || ulpNum(a, hi)) ? 1 : 2;
}

function rowFitGeneric(kind, actual, truth, outside) {
	const valid = truth.filter(Array.isArray);
	if (!Array.isArray(actual) || !valid.length) {
		const fit = quantity(actual == null ? actual : "present", truth.map(r => r == null ? r : "present"));
		if (fit === 2 && outside) outside.push("presence");
		return fit;
	}
	let grade = valid.length === truth.length ? 0 : 1;
	for (let i = 0; i < actual.length; i++) {
		if (kind === "f" && i >= 3 && i < 7) continue;
		const fit = quantity(actual[i], valid.map(r => r[i]));
		if (fit === 2 && outside) outside.push(quantities[kind][i]);
		if (fit > grade) grade = fit;
	}
	if (kind === "f") {
		let worst = 0;
		for (let i = 0; i < valid.length; i++) {
			const ang = angleArr(actual, valid[i]);
			worst = Math.max(worst,rotationExcess(ang,actual,3,valid[i],3));
		}
		if (worst > 0) {
			let spread = 0;
			for (let i = 1; i < valid.length; i++) for (let j = 0; j < i; j++) {
				const s = angleArr(valid[i], valid[j]);
				if (s > spread) spread = s;
			}
			const fit = worst <= spread ? 1 : 2;
			if (fit === 2 && outside) outside.push("rotation");
			if (fit > grade) grade = fit;
		}
	}
	return grade;
}

function outcomesFast(backing, frames) {
	if (!backing) return { present: false, moved: false };
	const f64 = backing.f64;
	const state = backing.state;
	const end = Math.min(frames + 1, backing.first + backing.count);
	let initF = -1;
	for (let f = backing.first; f < end; f++) {
		if (state[f] === 2) { initF = f; break; }
	}
	if (initF < 0) return { present: false, moved: false };
	const ib = initF * 13;
	const ix = f64[ib], iy = f64[ib + 1], iz = f64[ib + 2];
	const iqx = f64[ib + 3], iqy = f64[ib + 4], iqz = f64[ib + 5], iqw = f64[ib + 6];
	let settled = frames + 1, moved = false;
	let ss0 = 0, ss1 = 0, ss2 = 0, ss3 = 0;
	let n0 = 0, n1 = 0, n2 = 0, n3 = 0;
	for (let f = backing.first; f < end; f++) {
		if (state[f] !== 2) continue;
		const b = f * 13;
		if (!moved) {
			if (dist3(ix, iy, iz, f64[b], f64[b + 1], f64[b + 2]) > 0.01
				|| angle4(iqx, iqy, iqz, iqw, f64[b + 3], f64[b + 4], f64[b + 5], f64[b + 6]) > 0.1) {
				moved = true;
			}
		}
		const vx = f64[b + 7], vy = f64[b + 8], vz = f64[b + 9];
		const wx = f64[b + 10], wy = f64[b + 11], wz = f64[b + 12];
		const speed = hypot3(vx, vy, vz);
		const spin = hypot3(wx, wy, wz);
		if (speed > 0.01 || spin > 0.01) settled = frames + 1;
		else if (f < settled) settled = f;
		const bin = Math.min(3, Math.floor(f * 4 / (frames + 1)));
		const sq = speed * speed;
		if (bin <= 0) { ss0 += sq; n0++; }
		else if (bin === 1) { ss1 += sq; n1++; }
		else if (bin === 2) { ss2 += sq; n2++; }
		else { ss3 += sq; n3++; }
	}
	const hasLast = state[frames] === 2;
	const lb = frames * 13;
	return {
		present: hasLast,
		...(hasLast ? { x: f64[lb], y: f64[lb + 1], z: f64[lb + 2] } : {}),
		moved,
		settled: hasLast && settled <= frames - 4 ? settled : null,
		meanSpeedSquared1: ss0 / (n0 || 1),
		meanSpeedSquared2: ss1 / (n1 || 1),
		meanSpeedSquared3: ss2 / (n2 || 1),
		meanSpeedSquared4: ss3 / (n3 || 1),
	};
}

function noteFit(value, values) {
	const tokens = v => typeof v === "string" ? v.split(/\s+/).map(s => numberRe.test(s) ? Number(s) : s) : [];
	const fields = tokens(value), references = values.map(tokens);
	const compatible = references.filter(r => r.length === fields.length);
	if (!compatible.length) return 2;
	return Math.max(compatible.length === values.length ? 0 : 1, ...fields.map((v, i) => quantity(v, compatible.map(r => r[i]))));
}

function eventGroups(sequence) {
	const byPayload = new Map();
	for (const event of sequence) {
		const key = JSON.stringify(event.value.split(/\s+/).map(s => numberRe.test(s) ? null : s));
		let list = byPayload.get(key);
		if (!list) { list = []; byPayload.set(key, list); }
		list.push(event);
	}
	return byPayload;
}

function notesByFrame(sequence) {
	const byFrame = new Map();
	for (const { frame, value } of sequence) {
		let list = byFrame.get(frame);
		if (!list) { list = []; byFrame.set(frame, list); }
		list.push(value);
	}
	return byFrame;
}

// For an extra or omitted firing, align repeated identical payloads by their closest frame in order.
// Dynamic programming skips only on the longer side, so it always pairs the maximum possible count.
function align(a, b, intervals = false) {
	if (a.length === b.length) return a.map((_, i) => [i, i]);
	if (a.length > b.length) return align(b, a, intervals).map(([i, j]) => [j, i]);
	const slack = b.length - a.length;
	const choices = new Uint8Array(a.length * (slack + 1));
	let next = new Float64Array(slack + 1);
	let nextTouches = new Uint32Array(slack + 1), nextOffset = new Float64Array(slack + 1);
	for (let i = a.length - 1; i >= 0; i--) {
		const current = new Float64Array(slack + 1);
		const touches = new Uint32Array(slack + 1), offsets = new Float64Array(slack + 1);
		for (let d = slack; d >= 0; d--) {
			const x = a[i], y = b[i+d];
			const gap = intervals ? Math.max(x.bounds[0], y.bounds[0]) - Math.min(x.bounds[1], y.bounds[1]) : Math.abs(x-y);
			const pair = Math.max(0, gap) + next[d];
			// A shared boundary alone cannot establish simultaneous events. For
			// equally feasible pairings prefer the closest observed end times.
			const touch = nextTouches[d] + Number(intervals && gap === 0 && (x.bounds[0] !== y.bounds[0] || x.bounds[1] !== y.bounds[1]));
			const offset = nextOffset[d] + (intervals ? Math.abs(x.frame-y.frame) : 0);
			const skip = d < slack && (current[d+1] < pair || current[d+1] === pair &&
				(touches[d+1] < touch || touches[d+1] === touch && offsets[d+1] < offset));
			if (skip) {
				current[d] = current[d+1]; touches[d] = touches[d+1]; offsets[d] = offsets[d+1];
				choices[i * (slack + 1) + d] = 1;
			} else { current[d] = pair; touches[d] = touch; offsets[d] = offset; }
		}
		next = current;
		nextTouches = touches; nextOffset = offsets;
	}
	let skipped = 0;
	return a.map((_, i) => {
		while (choices[i * (slack + 1) + skipped]) skipped++;
		return [i, i + skipped];
	});
}

function endpointParts(traces, frames) {
	const parts = [];
	for (const label of keys(traces.slice(1).map(t => t.items))) {
		if (!traces.slice(1).some(t => t.items.get(label)?.kind === "f")) continue;
		const rows = traces.map(t => {
			const item = t.items.get(label);
			if (item?.kind !== "f") return null;
			const b = ensureBacking(item, frames);
			let first = b.first;
			while (first <= frames && b.state[first] !== 2) first++;
			const start = first <= frames ? rowToArray(b, first) : null;
			const end = item.uncertain?.has(frames) ? undefined : rowToArray(b, frames);
			const resting = start && end && Math.hypot(...end.slice(7,10)) <= 0.01 && Math.hypot(...end.slice(10)) <= 0.01;
			return { start, end, restAngle: resting ? angle4(...start.slice(3,7), ...end.slice(3,7)) : null };
		});
		const travel = Math.max(0, ...rows.slice(1).map(r => r?.start && r.end ? distanceArr(r.start, r.end, 0) : 0));
		parts.push({ label, rows, threshold: Math.max(2, 0.1 * travel) });
	}
	return parts;
}

// The free witness's physics steps in one PH: every take measured the same count
// and r-engine measured another (such as a held witness while Roblox's advances). The
// two engines then simulate different time in that PH, which is a divergence even
// where the remaining comparison has no shared time to sample.
export function clockDivergence(actual, takes) {
	const rEngine = actual.motionClock?.ticks, native = takes.map(t => t.motionClock?.ticks);
	if (!rEngine || native.some(t => !t || t.length !== rEngine.length)) return null;
	// PH1 carries the birth ticks, which depend on the creation phase (scored by phase groups).
	for (let i = 1; i < rEngine.length; i++) {
		const n = native[0][i];
		if (rEngine[i] == null || n == null || native.some(t => t[i] !== n) || rEngine[i] === n) continue;
		return { frame: i + 1, label: "physics clock", field: "witness steps", rEngine: rEngine[i], roblox: native.map(t => t[i]) };
	}
	return null;
}

export function compare(s, actual, takes) {
	if (!takes.some(t => t.motionClock)) {
		const result=compareOnGrid(s,actual,takes);
		result.precision=precisionOnGrid(actual,takes,s.frames,angleArr);
		return result;
	}
	const aligned = prepareTimeComparison(s.frames, actual, takes);
	const result = compareOnGrid({ ...s, frames: aligned.frames }, aligned.actual, aligned.takes);
	result.alignment = aligned.summary;
	result.precision=precisionOnGrid(aligned.actual,aligned.takes,aligned.frames,angleArr);
	if (aligned.summary.coverage!=="full") result.precision.bitExact=false;
	if (result.first) result.first.time = aligned.describe(result.first);
	// r-engine's own physics clock leaving Roblox's (a step of a different length after PH1) is reported on every row:
	// from that PH on the trajectories are compared at equal simulated time, across frames that no longer pair up.
	const clock = clockDivergence(actual, takes);
	if (clock) result.clockDivergence = clock;
	const clockMiss = aligned.summary.coverage === "partial" && result.status !== "diverged" && clock;
	if (clockMiss) {
		result.assessedStatus = result.status;
		result.status = "diverged";
		result.first = clockMiss;
	} else if (aligned.summary.coverage === "partial" && result.status !== "diverged") {
		result.assessedStatus = result.status;
		result.status = "error";
		result.error = "incomplete simulated-time coverage";
	}
	return result;
}

function compareOnGrid(s, actual, takes, retry) {
	let grade = 0, first = null;
	const items = Object.create(null), observations = [], eventDetails = [];
	const totals = { matched: 0, missing: 0, extra: 0 };
	const max = emptyErrors(), final = emptyErrors(), spread = emptyErrors();
	const traces = [actual, ...takes];
	const parts = s.strictTrajectory ? [] : retry?.parts ?? endpointParts(traces, s.frames);
	let distribution = retry?.distribution ?? endpointDistribution(parts, traces);
	const chaotic = !s.strictTrajectory && (s.tags.has("chaotic") || Boolean(distribution));
	const chosen = distribution?.classes.find(c => c.label === distribution.rEngineClass)?.takes;
	const references = values => chosen ? chosen.map(n => values[n-1]) : values;
	const numTakes = takes.length;
	const frames = s.frames;

	function assess(level, frame, label, field, value, truth) {
		if (level > grade) grade = level;
		if (level === 2 && (!first || frame < first.frame)) {
			first = { frame, label, field, rEngine: value ?? null, roblox: truth.map(v => v ?? null) };
		}
	}

	if (distribution?.classes.length > 1) {
		assess(chosen ? 1 : 2, frames, distribution.trigger.label, "observed outcome", distribution.rEngineClass ?? "unobserved",
			takes.map((_,i) => distribution.classes.find(c => c.takes.includes(i+1)).label));
	}

	const validIdx = new Int32Array(numTakes);
	const peakAbs = new Float64Array(13);
	const peakVal = new Float64Array(13);
	const peakFrame = new Int32Array(13);
	const peakOrder = [];

	for (const label of keys([actual.items, ...takes.map(t => t.items)])) {
		const aRaw = actual.items.get(label);
		const refsRaw = takes.map(t => t.items.get(label));
		const kind = aRaw?.kind || refsRaw.find(Boolean).kind;
		const stat = { kind, firstFrame: null, max: emptyErrors(), final: null, spread: emptyErrors() };
		if (kind === "f") stat.componentExcess = {};
		if (chaotic && kind === "f") stat.trajectoryFirstFrame = null;
		if (kind === "h") stat.moveDirection = { max: 0, final: null, spread: 0 };
		items[label] = stat;
		const kindMismatch = refsRaw.some(r => r && r.kind !== kind);
		if (kindMismatch) {
			const present = [aRaw, ...refsRaw].filter(Boolean);
			const start = group => Math.min(...group.map(r => r.rows.keys().next().value ?? Infinity));
			const ph = Math.max(start(present.filter(r => r.kind === kind)), start(present.filter(r => r.kind !== kind)));
			if (ph <= frames) { stat.firstFrame = ph; assess(2, ph, label, "trace kind", kind, refsRaw.map(r => r?.kind)); }
		}

		const a = ensureBacking(aRaw, frames);
		const refs = refsRaw.map(r => (r && r.kind === kind ? ensureBacking(r, frames) : null));
		const transitions = refsRaw.map(r => r?.uncertain).filter(Boolean);

		if (kind === "f") {
			const reused = retry?.prevItems?.[label];
			if (reused && !kindMismatch && !transitions.length) {
				stat.max = reused.max;
				stat.final = reused.final;
				stat.spread = reused.spread;
				stat.componentExcess = reused.componentExcess;
				stat.trajectoryFirstFrame = reused.firstFrame;
				widen(max, stat.max);
				if (stat.final) widen(final, stat.final);
				widen(spread, stat.spread);
				if (chaotic) {
					const value = outcomesFast(a, frames);
					const truth = refs.map(r => outcomesFast(r, frames));
					stat.outcome = { rEngine: value, roblox: truth };
					for (const name of new Set([value, ...truth].flatMap(Object.keys))) {
						const values = truth.map(t => t[name]);
						const level = quantity(value[name], references(values));
						if (level === 2) stat.firstFrame ??= frames;
						assess(level, frames, label, name, value[name], values);
					}
				}
				continue;
			}
			const aF64 = a ? a.f64 : null;
			const aState = a ? a.state : null;
			let maxPos = -1, maxRot = -1, maxLin = -1, maxAng = -1;
			let spPos = -1, spRot = -1, spLin = -1, spAng = -1;
			const twoTakes = numTakes === 2;
			const r0 = refs[0], r1 = twoTakes ? refs[1] : null;
			const r0F64 = r0 ? r0.f64 : null, r0State = r0 ? r0.state : null;
			const r1F64 = r1 ? r1.f64 : null, r1State = r1 ? r1.state : null;
			peakAbs.fill(0);
			peakFrame.fill(-1);
			peakOrder.length = 0;

			for (let f = 0; f <= frames; f++) {
				if (transitions.some(points => points.has(f))) continue;
				const b = f * 13;
				const aPres = aState ? aState[f] : 0;
				let level;

				if (twoTakes && aPres === 2 && r0State && r0State[f] === 2 && r1State && r1State[f] === 2) {
					level = 0;
					for (let k = 0; k < 13; k++) {
						if (k === 3) { k = 6; continue; }
						const av = aF64[b + k], v0 = r0F64[b + k], v1 = r1F64[b + k];
						if (av === v0 && av === v1) continue;
						let fit;
						if (v0 === v1) {
							fit = ulpNum(av, v0) ? 0 : 2;
						} else if (ulpNum(av, v0) && ulpNum(av, v1)) {
							fit = 0;
						} else {
							const lo = v0 < v1 ? v0 : v1;
							const hi = v0 > v1 ? v0 : v1;
							fit = (av >= lo || ulpNum(av, lo)) && (av <= hi || ulpNum(av, hi)) ? 1 : 2;
						}
						if (fit === 2) {
							const lo = v0 < v1 ? v0 : v1;
							const hi = v0 > v1 ? v0 : v1;
							const excess = av - (av < lo ? lo : hi);
							const absEx = excess < 0 ? -excess : excess;
							if (absEx > peakAbs[k]) {
								if (peakFrame[k] < 0) peakOrder.push(k);
								peakAbs[k] = absEx;
								peakVal[k] = excess;
								peakFrame[k] = f;
							}
						}
						if (fit > level) level = fit;
					}
					const ax = aF64[b + 3], ay = aF64[b + 4], az = aF64[b + 5], aw = aF64[b + 6];
					const r0x = r0F64[b + 3], r0y = r0F64[b + 4], r0z = r0F64[b + 5], r0w = r0F64[b + 6];
					const r1x = r1F64[b + 3], r1y = r1F64[b + 4], r1z = r1F64[b + 5], r1w = r1F64[b + 6];
					const ang0=angle4(ax,ay,az,aw,r0x,r0y,r0z,r0w);
					const rotSpread=angle4(r0x,r0y,r0z,r0w,r1x,r1y,r1z,r1w);
					const ang1=rotSpread===0?ang0:angle4(ax,ay,az,aw,r1x,r1y,r1z,r1w);
					const worst=Math.max(rotationExcess(ang0,aF64,b+3,r0F64,b+3),rotationExcess(ang1,aF64,b+3,r1F64,b+3));
					if(worst>0)level=Math.max(level,worst<=rotSpread?1:2);

					const sPos = dist3(r0F64[b], r0F64[b + 1], r0F64[b + 2], r1F64[b], r1F64[b + 1], r1F64[b + 2]);
					const sLin = dist3(r0F64[b + 7], r0F64[b + 8], r0F64[b + 9], r1F64[b + 7], r1F64[b + 8], r1F64[b + 9]);
					const sAng = dist3(r0F64[b + 10], r0F64[b + 11], r0F64[b + 12], r1F64[b + 10], r1F64[b + 11], r1F64[b + 12]);
					if (sPos > spPos) spPos = sPos;
					if (rotSpread > spRot) spRot = rotSpread;
					if (sLin > spLin) spLin = sLin;
					if (sAng > spAng) spAng = sAng;

					const ePos = dist3(aF64[b], aF64[b + 1], aF64[b + 2], r0F64[b], r0F64[b + 1], r0F64[b + 2]);
					const eLin = dist3(aF64[b + 7], aF64[b + 8], aF64[b + 9], r0F64[b + 7], r0F64[b + 8], r0F64[b + 9]);
					const eAng = dist3(aF64[b + 10], aF64[b + 11], aF64[b + 12], r0F64[b + 10], r0F64[b + 11], r0F64[b + 12]);
					if (ePos > maxPos) maxPos = ePos;
					if (ang0 > maxRot) maxRot = ang0;
					if (eLin > maxLin) maxLin = eLin;
					if (eAng > maxAng) maxAng = eAng;
					if (f === frames) {
						const fin = { position: ePos, rotation: ang0, linear: eLin, angular: eAng };
						stat.final = fin;
						widen(final, fin);
					}
				} else {
					let validCount = 0;
					for (let t = 0; t < numTakes; t++) {
						const rt = refs[t];
						if (rt && rt.state[f] === 2) validIdx[validCount++] = t;
					}
					if (aPres === 2 && validCount > 0) {
						const allValid = validCount === numTakes;
						level = allValid ? 0 : 1;
						for (let k = 0; k < 13; k++) {
							if (k === 3) { k = 6; continue; }
							const av = aF64[b + k];
							const fit = quantityScalarN(av, refs, validIdx, validCount, b + k);
							if (fit === 2 && allValid) {
								let lo = Infinity, hi = -Infinity;
								for (let t = 0; t < numTakes; t++) {
									const rv = refs[t].f64[b + k];
									if (rv < lo) lo = rv;
									if (rv > hi) hi = rv;
								}
								const excess = av - (av < lo ? lo : hi);
								const absEx = excess < 0 ? -excess : excess;
								if (absEx > peakAbs[k]) {
									if (peakFrame[k] < 0) peakOrder.push(k);
									peakAbs[k] = absEx;
									peakVal[k] = excess;
									peakFrame[k] = f;
								}
							}
							if (fit > level) level = fit;
						}
						const ax = aF64[b + 3], ay = aF64[b + 4], az = aF64[b + 5], aw = aF64[b + 6];
						let worst = 0;
						for (let i = 0; i < validCount; i++) {
							const rf = refs[validIdx[i]].f64;
							const ang = angle4(ax, ay, az, aw, rf[b + 3], rf[b + 4], rf[b + 5], rf[b + 6]);
							worst=Math.max(worst,rotationExcess(ang,aF64,b+3,rf,b+3));
						}
						let rotSpread = 0;
						for (let i = 1; i < validCount; i++) {
							const rfi = refs[validIdx[i]].f64;
							for (let j = 0; j < i; j++) {
								const rfj = refs[validIdx[j]].f64;
								const sPos = dist3(rfi[b], rfi[b + 1], rfi[b + 2], rfj[b], rfj[b + 1], rfj[b + 2]);
								const sRot = angle4(rfi[b + 3], rfi[b + 4], rfi[b + 5], rfi[b + 6], rfj[b + 3], rfj[b + 4], rfj[b + 5], rfj[b + 6]);
								const sLin = dist3(rfi[b + 7], rfi[b + 8], rfi[b + 9], rfj[b + 7], rfj[b + 8], rfj[b + 9]);
								const sAng = dist3(rfi[b + 10], rfi[b + 11], rfi[b + 12], rfj[b + 10], rfj[b + 11], rfj[b + 12]);
								if (sRot > rotSpread) rotSpread = sRot;
								if (sPos > spPos) spPos = sPos;
								if (sRot > spRot) spRot = sRot;
								if (sLin > spLin) spLin = sLin;
								if (sAng > spAng) spAng = sAng;
							}
						}
						if (worst > 0) {
							const rfit = worst <= rotSpread ? 1 : 2;
							if (rfit > level) level = rfit;
						}
						if (r0State && r0State[f] === 2) {
							const ePos = dist3(aF64[b], aF64[b + 1], aF64[b + 2], r0F64[b], r0F64[b + 1], r0F64[b + 2]);
							const eRot = angle4(ax, ay, az, aw, r0F64[b + 3], r0F64[b + 4], r0F64[b + 5], r0F64[b + 6]);
							const eLin = dist3(aF64[b + 7], aF64[b + 8], aF64[b + 9], r0F64[b + 7], r0F64[b + 8], r0F64[b + 9]);
							const eAng = dist3(aF64[b + 10], aF64[b + 11], aF64[b + 12], r0F64[b + 10], r0F64[b + 11], r0F64[b + 12]);
							if (ePos > maxPos) maxPos = ePos;
							if (eRot > maxRot) maxRot = eRot;
							if (eLin > maxLin) maxLin = eLin;
							if (eAng > maxAng) maxAng = eAng;
							if (f === frames) {
								const fin = { position: ePos, rotation: eRot, linear: eLin, angular: eAng };
								stat.final = fin;
								widen(final, fin);
							}
						}
					} else {
						const row = rowToArray(a, f);
						const truth = refs.map(r => rowToArray(r, f));
						level = rowFitGeneric("f", row, truth);
						if (validCount > 0) {
							for (let i = 1; i < validCount; i++) {
								const rfi = refs[validIdx[i]].f64;
								for (let j = 0; j < i; j++) {
									const rfj = refs[validIdx[j]].f64;
									const sPos = dist3(rfi[b], rfi[b + 1], rfi[b + 2], rfj[b], rfj[b + 1], rfj[b + 2]);
									const sRot = angle4(rfi[b + 3], rfi[b + 4], rfi[b + 5], rfi[b + 6], rfj[b + 3], rfj[b + 4], rfj[b + 5], rfj[b + 6]);
									const sLin = dist3(rfi[b + 7], rfi[b + 8], rfi[b + 9], rfj[b + 7], rfj[b + 8], rfj[b + 9]);
									const sAng = dist3(rfi[b + 10], rfi[b + 11], rfi[b + 12], rfj[b + 10], rfj[b + 11], rfj[b + 12]);
									if (sPos > spPos) spPos = sPos;
									if (sRot > spRot) spRot = sRot;
									if (sLin > spLin) spLin = sLin;
									if (sAng > spAng) spAng = sAng;
								}
							}
						}
					}
				}

				if (level === 2) {
					if (chaotic) stat.trajectoryFirstFrame ??= f;
					else stat.firstFrame ??= f;
				}
				if (!chaotic) {
					if (level > grade) grade = level;
					if (level === 2 && (!first || f < first.frame)) {
						const row = rowToArray(a, f);
						const truth = refs.map(r => rowToArray(r, f));
						const outside = [];
						rowFitGeneric("f", row, truth, outside);
						first = { frame: f, label, field: "pose and velocities", rEngine: row ?? null, roblox: truth.map(v => v ?? null), outside };
					}
				}
			}

			if (maxPos >= 0) { stat.max.position = maxPos; stat.max.rotation = maxRot; stat.max.linear = maxLin; stat.max.angular = maxAng; }
			if (spPos >= 0) { stat.spread.position = spPos; stat.spread.rotation = spRot; stat.spread.linear = spLin; stat.spread.angular = spAng; }
			for (let p = 0; p < peakOrder.length; p++) {
				const k = peakOrder[p];
				const pf = peakFrame[k];
				const pb = pf * 13 + k;
				const component = quantities.f[k];
				const roblox = twoTakes ? [r0F64[pb], r1F64[pb]] : refs.map(r => r.f64[pb]);
				stat.componentExcess[component] = { frame: pf, component, excess: peakVal[k], rEngine: aF64[pb], roblox };
			}
			widen(max, stat.max);
			widen(spread, stat.spread);

			if (chaotic) {
				const value = outcomesFast(a, frames);
				const truth = refs.map(r => outcomesFast(r, frames));
				stat.outcome = { rEngine: value, roblox: truth };
				for (const name of new Set([value, ...truth].flatMap(Object.keys))) {
					if (transitions.length && (!["present","x","y","z"].includes(name) || transitions.some(points => points.has(frames)))) {
						(stat.outcome.unassessed ??= []).push(name);
						continue;
					}
					const values = truth.map(t => t[name]);
					const level = quantity(value[name], references(values));
					if (level === 2) stat.firstFrame ??= frames;
					assess(level, frames, label, name, value[name], values);
				}
			}
		} else {
			for (let f = 0; f <= frames; f++) {
				if (transitions.some(points => points.has(f))) continue;
				const row = rowToArray(a, f);
				const truth = refs.map(r => rowToArray(r, f));
				const scoped = distribution ? references(truth) : truth;
				const level = rowFitGeneric("h", row, scoped);
				if (!distribution || f === frames) {
					if (level === 2) stat.firstFrame ??= f;
					const earliest = level === 2 && (!first || f < first.frame);
					assess(level, f, label, "humanoid", row, truth);
					if (earliest) { first.outside = []; rowFitGeneric("h", row, scoped, first.outside); }
				} else if (level === 2) stat.trajectoryFirstFrame ??= f;
				const values = truth.filter(Array.isArray);
				for (let i = 1; i < values.length; i++) for (let j = 0; j < i; j++) {
					const sp = distanceArr(values[i], values[j], 2);
					if (sp > stat.moveDirection.spread) stat.moveDirection.spread = sp;
				}
				if (row && truth[0]) {
					const err = distanceArr(row, truth[0], 2);
					if (err > stat.moveDirection.max) stat.moveDirection.max = err;
					if (f === frames) stat.moveDirection.final = err;
				}
			}
		}
	}

	for (const label of keys([actual.notes, ...takes.map(t => t.notes)])) {
		const maps = [actual, ...takes].map(t => notesByFrame(t.notes.get(label) ?? []));
		for (const f of keys(maps)) {
			const [here, ...refs] = maps.map(m => m.get(f) ?? []);
			if (actual.unassessedNotes?.has(f)) {
				if (quantity(here.length, refs.map(r => r.length)) === 2 || here.some((v,i) => noteFit(v, refs.map(r => r[i]).filter(v => v != null)) === 2))
					observations.push({ frame: f, label, scope: "authored checkpoint outside shared time", rEngine: here, roblox: refs });
				continue;
			}
			assess(quantity(here.length, references(refs).map(r => r.length)), f, label, "note count", here.length, refs.map(r => r.length));
			for (const [i, value] of here.entries()) {
				const values = refs.map(r => r[i] ?? null);
				const level = noteFit(value, references(values).filter(v => v !== null));
				if (level === 2) observations.push({ frame: f, label, rEngine: value, roblox: values });
				assess(level, f, label, "note", value, values);
			}
		}
	}
	for (const label of keys([actual.events, ...takes.map(t => t.events)])) {
		const groups = [actual, ...takes].map(t => eventGroups(t.events.get(label) ?? []));
		for (const key of keys(groups)) {
			const lists = groups.map(group => (group.get(key) ?? []).slice().sort((a, b) => a.frame - b.frame));
			const crossing = lists.map(list => list.filter(e => e.crossing).length);
			const [evts, ...referenceEvents] = lists.map(list => list.filter(e => !e.crossing));
			const evFrames = evts.map(e => e.frame), refs = referenceEvents.map(list => list.map(e => e.frame));
			const value = lists.find(list => list.length)[0].value;
			const paired = refs.map((r, k) => evts[0]?.bounds ? align(evts, referenceEvents[k], true) : align(evFrames, r)), pairs = paired[0];
			const balance = paired.map((matches, k) => {
				const used = new Set(matches.map(([i]) => i)), usedRef = new Set(matches.map(([,j]) => j));
				const absent = referenceEvents[k].map((_, j) => j).filter(j => !usedRef.has(j));
				const excess = evts.map((_, i) => i).filter(i => !used.has(i));
				const fits = (a,b) => noteFit(a,[b]) < 2;
				const maybeMissing = possibleBoundaryPairs(absent, lists[0].filter(e => e.crossing), matches.at(-1)?.[1] ?? -1, referenceEvents[k], fits);
				const maybeExtra = possibleBoundaryPairs(excess, lists[k+1].filter(e => e.crossing), matches.at(-1)?.[0] ?? -1, evts, fits);
				const countDifference = evts.length - referenceEvents[k].length;
				return { missing: absent.filter(j => !maybeMissing.has(j)).map(j => refs[k][j]),
					extra: excess.filter(i => !maybeExtra.has(i)).map(i => evFrames[i]),
					possible: [countDifference - maybeExtra.size, countDifference + maybeMissing.size] };
			});
			const { missing, extra } = balance[0];
			totals.matched += pairs.length;
			totals.missing += missing.length;
			totals.extra += extra.length;
			const byTake = paired.map(matches => new Map(matches));
			const offsets = pairs.map(([i, j]) => evFrames[i] - refs[0][j]);
			const detail = { label, value, offsets, missing, extra, roblox: refs };
			if (lists.some(list => list.some(e => e.bounds))) {
				detail.sourceFrames = lists.map(list => list.map(e => e.nativeFrame));
				detail.offsetSeconds = pairs.map(([i, j]) => [(evts[i].bounds[0] - referenceEvents[0][j].bounds[1]) / 60,
					(evts[i].bounds[1] - referenceEvents[0][j].bounds[0]) / 60]);
				if (crossing.some(Boolean)) detail.boundaryCounts = crossing;
			}
			eventDetails.push(detail);
			let countGrade = quantity(evFrames.length, references(refs).map(r => r.length));
			if (crossing.some(Boolean)) {
				const lo = Math.min(...references(balance.map(b => b.possible[0])));
				const hi = Math.max(...references(balance.map(b => b.possible[1])));
				countGrade = lo > 0 || hi < 0 ? 2 : 1;
			}
			assess(countGrade, Math.ceil(Math.min(missing[0] ?? frames, extra[0] ?? frames)), label, "event count", evFrames.length, refs.map(r => r.length));
			// Same-label events in one frame whose order Roblox's takes do not agree on (Studio 0.749 fires the
			// TouchEnded of several NoCollisionConstraint pairs in a different order every take) are compared as
			// that frame's multiset of payloads. Where every take agrees, the order is part of the truth.
			const sameFrame = new Map();
			evFrames.forEach((f, i) => sameFrame.set(f, [...(sameFrame.get(f) ?? []), i]));
			const unordered = new Map();
			for (const [f, group] of sameFrame) {
				if (group.length < 2) continue;
				const sequences = referenceEvents.map((list, k) => group.every(g => byTake[k].has(g)) ? group.map(g => list[byTake[k].get(g)].value) : null);
				const known = references(sequences).filter(Boolean);
				const key = list => JSON.stringify(list);
				if (known.length < 2 || known.every(list => key(list) === key(known[0]))) continue;
				const sorted = list => key([...list].sort());
				const mine = sorted(group.map(g => evts[g].value));
				// Only an exact multiset match replaces the ordered check, so the rule can clear an order Roblox
				// does not fix but never fails a frame the ordered check would pass.
				const matching = known.filter(list => sorted(list) === mine).length;
				if (!matching) continue;
				unordered.set(f, { group, level: matching === known.length ? 0 : 1, sequences });
			}
			evFrames.forEach((f, i) => {
				const takeFrames = refs.map((r, k) => byTake[k].has(i) ? r[byTake[k].get(i)] : null);
				const observed = takeFrames.filter(v => v !== null);
				if (!observed.length) return;
				if (!chaotic && evts[i].bounds) {
					const windows = referenceEvents.map((list, k) => byTake[k].has(i) ? list[byTake[k].get(i)].bounds : null);
					const level = eventTimeGrade(evts[i].bounds, windows.filter(Boolean));
					const frame = Math.ceil(Math.min(f, Math.max(...observed)));
					const earliest = level === 2 && (!first || frame < first.frame);
					assess(level, frame, label, "event interval (seconds)", evts[i].bounds.map(t => t / 60), windows.map(w => w?.map(t => t / 60)));
					if (earliest) first.sourceFrames = { rEngine: evts[i].nativeFrame,
						roblox: referenceEvents.map((list, k) => list[byTake[k].get(i)]?.nativeFrame ?? null) };
				} else if (!chaotic) assess(quantity(f, observed), Math.min(f, ...observed), label, "event frame", f, takeFrames);
				const multiset = unordered.get(f);
				if (multiset) {
					if (multiset.group[0] === i) assess(multiset.level, f, label, "same-frame event payloads (any order)", multiset.group.map(g => evts[g].value), multiset.sequences);
					return;
				}
				const payloads = referenceEvents.map((list, k) => byTake[k].has(i) ? list[byTake[k].get(i)].value : null);
				assess(noteFit(evts[i].value, references(payloads).filter(v => v !== null)), f, label, "event payload", evts[i].value, payloads);
			});
		}
	}
	if (!distribution) {
		let trigger = null;
		for (const p of parts) {
			const width = items[p.label]?.spread.position;
			if (width > p.threshold && (!trigger || width / p.threshold > trigger.spread / trigger.threshold))
				trigger = { label: p.label, spread: width, threshold: p.threshold };
		}
		if (trigger) {
			distribution = rangeDistribution(trigger, takes.length);
			if (!chaotic) return compareOnGrid(s, actual, takes, { parts, distribution, prevItems: items });
		}
	}
	return { status: ["exact", "within-spread", "diverged"][grade], first, max, final, spread, items, events: totals, eventDetails, notes: observations,
		...(distribution ? { outcomeDistribution: { ...distribution,
			rEngineClass: grade === 2 && distribution.reason !== "distinct endpoints" ? null : distribution.rEngineClass,
			matchesObservedOutcomes: grade < 2 } } : {}) };
}
