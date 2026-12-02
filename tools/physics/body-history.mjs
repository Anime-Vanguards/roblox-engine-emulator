import fs from "node:fs";
import path from "node:path";
import { classifyIntegrations } from "./birth.mjs";
import { createHash, randomUUID } from "node:crypto";
import * as zlib from "node:zlib";

const widths = [3, 9, 3, 3];

export function collectBodyPages(lines, descriptor, frames) {
	const blocks = [], trace = [];
	let current = [], expectedPages = 0;
	for (const line of lines) {
		if (!line.startsWith("PH-OBJECTS ")) { trace.push(line); continue; }
		const found = /^PH-OBJECTS (\d+) (\d+) (\d+) ([A-Za-z0-9+/]+={0,2})$/.exec(line);
		if (!found) throw new Error("Malformed body history page.");
		const [, block, page, last, data] = found;
		if (Number(block) !== blocks.length + 1 || Number(page) !== current.length + 1 ||
			Number(last) < Number(page) || (current.length && Number(last) !== expectedPages))
			throw new Error("Body history pages are incomplete or out of order.");
		expectedPages = Number(last);
		current.push(data);
		if (current.length === expectedPages) { blocks.push(current.join("")); current = []; }
	}
	if (!descriptor || descriptor.version !== 1 || descriptor.samples !== frames + 1 ||
		!Number.isSafeInteger(descriptor.parts) || descriptor.parts < 0 ||
		!Number.isSafeInteger(descriptor.changes) || descriptor.changes < 0 ||
		current.length || blocks.length !== descriptor.blocks)
		throw new Error("Incomplete body history. Repeat the witnessed capture.");
	const history = { ...descriptor, data: blocks };
	const summary = inspectBodyHistory(history);
	return { history: { ...history, sha256: summary.sha256 }, trace };
}

function unpack(block) {
	if (typeof zlib.zstdDecompressSync !== "function") throw new Error("Reading native body histories requires Node 22.15 or newer with Zstandard support.");
	return zlib.zstdDecompressSync(Buffer.from(block, "base64"), { maxOutputLength: 66 * 1024 });
}

// A visitor receives each changed state. All intervening PHs retain exactly
// those bytes. The local raw take owns the blocks, and Git keeps their digest.
export function inspectBodyHistory(history, visit) {
	const hash = createHash("sha256"), previous = new Map(), changedAt = new Map();
	let changes = 0, lastFrame = 0;
	for (const block of history.data) {
		const bytes = unpack(block);
		hash.update(bytes);
		for (let offset = 0; offset < bytes.length;) {
			if (offset + 9 > bytes.length) throw new Error("Truncated body history header.");
			const frame = bytes.readUInt32LE(offset), id = bytes.readUInt32LE(offset + 4), mask = bytes[offset + 8];
			offset += 9;
			if (frame < lastFrame || frame >= history.samples || id < 1 || id > history.parts || mask > 63 ||
				changedAt.get(id) === frame || (mask && !(mask & 16)))
				throw new Error("Invalid body frame, identity or presence.");
			lastFrame = frame;
			changedAt.set(id, frame);
			changes++;
			const old = previous.get(id);
			if (!mask) { previous.set(id, null); visit?.({frame, id, state: null}); continue; }
			if (!old && (mask & 15) !== 15) throw new Error("Body appeared without an initial pose and velocity.");
			const groups = old ? [...old.groups] : [];
			for (let g = 0; g < 4; g++) {
				if (!(mask & (1 << g))) continue;
				const size = 8 * widths[g], end = offset + size;
				if (end > bytes.length) throw new Error("Truncated body state.");
				groups[g] = bytes.subarray(offset, end);
				offset = end;
			}
			const state = { anchored: Boolean(mask & 32), groups };
			previous.set(id, state);
			if (visit) {
				const vector = (group, n) => Array.from({length:widths[n]}, (_, k) => group.readDoubleLE(8*k));
				const [position, rotation, linear, angular] = groups.map(vector);
				visit({frame,id,state:{anchored:state.anchored,position,rotation,linear,angular}});
			}
		}
	}
	const sha256 = hash.digest("hex");
	if (changes !== history.changes || (history.sha256 && history.sha256 !== sha256))
		throw new Error("Body history count or checksum changed.");
	return {version:1,parts:history.parts,samples:history.samples,changes,blocks:history.blocks,sha256};
}

function sameVector(left,right) {
	return left.every((value,k) => Object.is(value,right[k]));
}
function interval(previous, current, gravity, observed) {
	if (!current || !previous) return { change: current ? "appeared" : "absent" };
	const held = ["position","rotation","linear","angular"].every(key => sameVector(previous[key], current[key]));
	const output = {change:held ? "held" : "moved"};
	if (previous.anchored || current.anchored || !observed || !(gravity > 0) ||
		current.linear[0] !== previous.linear[0] || current.linear[2] !== previous.linear[2]) return output;
	const ticks = (previous.linear[1] - current.linear[1]) * 240 / gravity;
	const n = Math.round(ticks);
	const spacing = v => v === 0 ? 2**-149 : 2**(Math.floor(Math.log2(Math.abs(v))) - 23);
	const tolerance = (n+2)*120/ gravity * Math.max(spacing(previous.linear[1]),spacing(current.linear[1]));
	if (n < 0 || n > 64 || tolerance >= .25 || Math.abs(n-ticks) > Math.max(.00005,tolerance) || (!n && !held)) return output;
	for (const axis of [0,2]) {
		const d = current.position[axis]-previous.position[axis], v = current.linear[axis];
		const positionalTolerance = (n+2)*Math.max(spacing(previous.position[axis]),spacing(current.position[axis]));
		if (Math.abs(d-v*n/240)>Math.max(1e-7,positionalTolerance)) return output;
	}
	const fit = classifyIntegrations(n,previous.position[1],current.position[1],previous.linear[1],current.linear[1],gravity);
	output.gravityCompatible = { ticks:n, sumSquared:fit.sumSquared, strides:fit.steps };
	return output;
}

const json = value => JSON.stringify(value, (_key,v) => typeof v === "number" ?
	(Object.is(v,-0) ? "-0" : Number.isFinite(v) ? v : String(v)) : v);

export function exportBodyFrames(file, filter, destination) {
	const raw = JSON.parse(fs.readFileSync(file, "utf8"));
	if (!raw.nativeSession || !raw.birth) throw new Error("Choose a native raw take recorded with capture --birth-witness.");
	const rows = [];
	let fd, temporary;
	if (destination) {
		fs.mkdirSync(path.dirname(path.resolve(destination)), {recursive:true});
		temporary = path.join(path.dirname(path.resolve(destination)), ".physics-bodies-"+randomUUID()+".tmp");
		fd = fs.openSync(temporary,"wx");
	}
	try {
		for (const [role,witness] of Object.entries(raw.birth)) {
			const history = witness.bodyStates;
			if (!history?.data) throw new Error("Body history unavailable on "+role+". Capture this source with --birth-witness.");
			const creation = witness.creations;
			const labels = new Map();
			for (const [id,, , ,classIndex,nameIndex] of creation.rows) {
				const desc = labels.get(id) ?? {class:creation.strings[classIndex-1],names:new Set()};
				desc.names.add(creation.strings[nameIndex-1]);
				labels.set(id,desc);
			}
			const selected = new Set([...labels].filter(([id,label]) => !filter || String(id)===filter || label.names.has(filter)).map(([id])=>id));
			const summary = { role, sha256:history.sha256, parts:history.parts, selected:selected.size, samples:history.samples, changes:history.changes };
			rows.push(summary);
			if (fd == null) { inspectBodyHistory(history); continue; }
			const clocks = witness.samples.split(" ").map(row=>row.split(",").map(Number));
			const states = new Map(), previous = new Map();
			let frame=0, lines=[];
			const write = data => { lines.push(json(data)+"\n"); if (lines.length>=256) {fs.writeSync(fd,lines.join(""));lines=[];} };
			write({type:"take",scenarioHash:raw.hash,session:raw.nativeSession,clock:raw.clockId,...summary});
			for (const id of selected) { const info=labels.get(id); write({type:"body",id,class:info.class,names:[...info.names]}); }
			function emit() {
				const sample=clocks[frame-1];
				const priorGravity=frame<=1?witness.ph0.g:clocks[frame-2][7];
				const gravity=sample && sample[6]===sample[7] && sample[7]===priorGravity ? sample[7] : null;
				for(const [id,state] of states) {
					const old=previous.get(id);
					write({type:"frame",role,frame,id,state,interval:interval(old,state,gravity,frame>0)});
					previous.set(id,state);
				}
			}
			inspectBodyHistory(history, record => {
				while(frame<record.frame){emit();frame++;}
				if(selected.has(record.id))states.set(record.id,record.state);
			});
			while(frame<history.samples){emit();frame++;}
			if(lines.length)fs.writeSync(fd,lines.join(""));
		}
		if (filter && !rows.some(r=>r.selected)) throw new Error("No body matched "+filter+". Omit --body to see the take size.");
		if (fd != null) {
			fs.closeSync(fd); fd=undefined;
			fs.linkSync(temporary,destination);
		}
		return rows;
	} finally {
		if (fd != null) fs.closeSync(fd);
		if (temporary) fs.unlinkSync(temporary);
	}
}
