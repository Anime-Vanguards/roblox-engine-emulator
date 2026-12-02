import fs from "node:fs";
import path from "node:path";
import { cacheDirectory, keepAcceptedTakes, resumeTakes } from "./truth.mjs";

// After a job timeout, a companion can shut down cleanly (64, exit 0) or have no final status.
export function nativeJobTimeout(native) {
	if (native?.success !== false || !Array.isArray(native.clients)) return false;
	const roles = [native.server, ...native.clients].filter(Boolean);
	return roles.some(role => role.nativeStatus === 623) && roles.every(({ nativeStatus, exitCode }) =>
		nativeStatus == null || nativeStatus === 0 || nativeStatus === 623 || (nativeStatus === 64 && exitCode === 0));
}

export async function recoverTimeouts(manifest, items, run, cache = cacheDirectory()) {
	const { scratch, takes } = manifest, mode = manifest.timing ? "timing" : "trace";
	const local = cache || path.join(scratch, "recovery-cache");
	let best = Object.values(manifest.resumed || {}).reduce((a, n) => a + n, 0), stalled = 0;
	for (let attempt = 1; ; attempt++) {
		try { return await run(manifest); }
		catch (error) {
			// Only the supervisor can attest the build, selected binary and native timeout.
			const native = error.nativeTimeout;
			if ((!native && !error.transportLost) || !items.length || manifest.calibration) throw error;
			const reason = native ? "native 623" : "a closed reply stream";
			const archive = path.join(scratch, "lost-sessions", String(attempt));
			if (native) for (const s of items) keepAcceptedTakes(s, scratch, takes, local, mode, native.sessionId, true);
			// Keep the evidence of each launch. A partial page or a rejected attempt has no
			// numbered take file and cannot enter the new session's set of accepted takes.
			for (const name of ["session", "clock.json", "clock-session", ...items.map(s => s.name)]) {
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
