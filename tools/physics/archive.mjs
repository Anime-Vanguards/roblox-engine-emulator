import fs from "node:fs";
import path from "node:path";
import { createHash, randomUUID } from "node:crypto";
import { here } from "./scenario.mjs";

export const archiveFormat = 4;
// Leave space for new manifests while other packages add their capture batches.
export const repositoryTarget = 4_800_000;
// Each NextGen folder under expected/ holds its whole corpus, so the parity page scores every scene with takes
// (.github/workflows/physics-corpus.yml).
export const nextgenRepositoryTarget = 68_000_000;
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

export function archiveDirectory() {
	if (process.env.R_ENGINE_PHYSICS_ARCHIVE) return path.resolve(process.env.R_ENGINE_PHYSICS_ARCHIVE);
	return path.resolve(process.env.R_ENGINE_PHYSICS_TRUTH_CACHE || path.join(here, "../../.cache/physics-truth"));
}

export function atomic(file, data) {
	fs.mkdirSync(path.dirname(file), { recursive: true });
	const temp = file + "." + randomUUID() + ".tmp";
	fs.writeFileSync(temp, data, { flag: "wx" });
	fs.renameSync(temp, file);
}

export function objectPath(key) {
	if (!/^[0-9a-f]{64}$/.test(key)) throw new Error("invalid full reference digest");
	return path.join(archiveDirectory(), "objects", key.slice(0, 2), key + ".json");
}

export class ArchiveUnavailable extends Error {
	constructor(archive) {
		super("Full reference unavailable. Restore object " + archive.sha256 + " in the physics archive or select it with R_ENGINE_PHYSICS_ARCHIVE.");
		this.reference = { storage: "local archive", coverage: "unavailable", sha256: archive.sha256, takes: archive.count };
	}
}

export function descriptor(truth, text) {
	const { studio, scenarioHash, preludeHash } = truth;
	return { format: archiveFormat, studio, scenarioHash, preludeHash, count: truth.takes.length,
		sha256: sha256(text), bytes: Buffer.byteLength(text) };
}

export function parseArchivedData(manifest, data, file) {
	if (!Number.isSafeInteger(manifest.bytes) || manifest.bytes < 1 || !Number.isSafeInteger(manifest.count) || manifest.count < 2)
		throw new Error("invalid full reference manifest");
	const buf = Buffer.isBuffer(data) ? data : Buffer.from(data.buffer, data.byteOffset, data.byteLength);
	if (buf.length !== manifest.bytes || sha256(buf) !== manifest.sha256) throw new Error("Corrupt full physics reference at " + file);
	const full = JSON.parse(buf);
	if (full.format !== 3 || full.scenarioHash !== manifest.scenarioHash || full.preludeHash !== manifest.preludeHash ||
		full.studio !== manifest.studio || full.takes?.length !== manifest.count) throw new Error("Archived reference identity differs from its manifest");
	return full;
}

export function readArchived(manifest) {
	const file = objectPath(manifest.sha256);
	if (!Number.isSafeInteger(manifest.bytes) || manifest.bytes < 1 || !Number.isSafeInteger(manifest.count) || manifest.count < 2)
		throw new Error("invalid full reference manifest");
	let data;
	try { data = fs.readFileSync(file); }
	catch (error) { if (error.code === "ENOENT") throw new ArchiveUnavailable(manifest); throw error; }
	return parseArchivedData(manifest, data, file);
}

export function storeArchived(manifest, text) {
	const file = objectPath(manifest.sha256);
	if (!fs.existsSync(file)) atomic(file, text);
	readArchived(manifest);
}
