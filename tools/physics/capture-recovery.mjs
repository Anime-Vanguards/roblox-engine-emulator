import fs from "node:fs";
import path from "node:path";
import { cacheDirectory, keepAcceptedTakes, resumeTakes } from "./truth.mjs";

// The native leader appends these records as soon as a role misses a tick.
export function frameClockFailure(text) {
	const record = /\b(?:lockstep_late|clock_overrun)\b[^\r\n]*/i.exec(text)?.[0];
	if (!record) return null;
	const error = new Error("The shared frame clock missed a tick (" + record + "). Retake the motion in a healthy session.");
	return Object.assign(error, { clockLost: record, sessionLost: true });
}

export function followFrameClock(file) {
	let offset = 0, tail = "";
	const buffer = Buffer.alloc(8192);
	return () => {
		let fd;
		try {
			fd = fs.openSync(file, "r");
			const size = fs.fstatSync(fd).size;
			if (size < offset) {
				offset = 0;
				tail = "";
			}
			while (offset < size) {
				const length = fs.readSync(fd, buffer, 0, Math.min(size - offset, buffer.length), offset);
				if (!length) break;
				offset += length;
				const text = tail + buffer.toString("utf8", 0, length);
				const failure = frameClockFailure(text);
				if (failure) return failure;
				// An append or buffer boundary can split either marker.
				tail = text.slice(-16);
			}
		} catch (error) {
			if (!["ENOENT", "EACCES", "EPERM", "EBUSY"].includes(error.code)) throw error;
		} finally {
			if (fd !== undefined) fs.closeSync(fd);
		}
		return null;
	};
}

// After a job timeout, a companion can shut down cleanly (64, exit 0) or have no final status.
export function nativeJobTimeout(native) {
	if (native?.success !== false || !Array.isArray(native.clients)) return false;
	const roles = [native.server, ...native.clients].filter(Boolean);
	return roles.some(role => role.nativeStatus === 623) && roles.every(({ nativeStatus, exitCode }) =>
		nativeStatus == null || nativeStatus === 0 || nativeStatus === 623 || (nativeStatus === 64 && exitCode === 0));
}

export async function recoverTimeouts(manifest, items, run, cache = cacheDirectory()) {
	const { scratch, takes } = manifest, mode = manifest.timing ? "timing" : "trace";
	// Traced takes never reach the shared raw cache.
	const local = (manifest.trace ? null : cache) || path.join(scratch, "recovery-cache");
	let best = Object.values(manifest.resumed || {}).reduce((a, n) => a + n, 0), stalled = 0;
	for (let attempt = 1; ; attempt++) {
		try { return await run(manifest); }
		catch (error) {
			// Only the supervisor can attest the build, selected binary and native timeout.
			const native = error.clockLost ? null : error.nativeTimeout;
			if ((!native && !error.transportLost && !error.clockLost) || !items.length || manifest.calibration) throw error;
			const reason = error.clockLost || (native ? "native 623" : "a closed reply stream");
			const archive = path.join(scratch, "lost-sessions", String(attempt));
			if (native) for (const s of items) keepAcceptedTakes(s, scratch, takes, local, mode, native.sessionId, true);
			// Keep the evidence of each launch. A partial page or a rejected attempt has no
			// numbered take file and cannot enter the new session's set of accepted takes.
			for (const name of ["session", "clock.json", "clock-session", "solver-trace.log", ...items.map(s => s.name)]) {
				const source = path.join(scratch, name), target = path.join(archive, name);
				if (!fs.existsSync(source)) continue;
				fs.mkdirSync(path.dirname(target), { recursive: true });
				fs.renameSync(source, target);
			}
			const resumed = {};
			for (const s of items) {
				const count = resumeTakes(s, scratch, takes, local, mode, manifest.birthWitness, manifest.creationResidue);
				if (count) resumed[s.name] = count;
			}
			const total = Object.values(resumed).reduce((a, n) => a + n, 0);
			stalled = total > best ? 0 : stalled + 1;
			best = Math.max(total, best);
			if (stalled >= 3) throw new Error(`Session lost to ${reason} three times without further progress. Retained ${total} takes. Repeat capture when the host can advance frames.`);
			console.error(`Session lost to ${reason}. Relaunching in this slot with ${total} completed takes.`);
			manifest = { ...manifest, resumed };
		}
	}
}
