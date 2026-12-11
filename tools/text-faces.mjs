#!/usr/bin/env node
// data/text-faces.json and data/text-cloud-faces.json: how TextService:GetTextBoundsAsync without a text layer
// (src/text_measure.rs) measures a Font face that is not one of the Enum.Font faces r-engine's tables hold. Runs
// tools/text-faces.luau in a playing client through the parity capture command (tools/parity/README.md "Capture harness
// contract") over the family files to try: those the Enum.Font items name, those the two files list, with --families <dir>
// every .json in a client's content/fonts/families folder, and with --cloud <id,...> those families of Roblox's font
// catalogue (rbxassetid://<id>, which a client downloads: the capture needs the network). The family files are swept in one
// client and the cloud families in another (a client refuses the 246th face it loads). data/text-faces.json holds the family
// files, data/text-cloud-faces.json the cloud families (read only when a run measures one), each:
//   families: the family files the client has (GetTextBoundsAsync of any other rbxasset:// family raises; r-engine raises too),
//             or the cloud families measured;
//   cloud:    (cloud families) the name of each and the faces it has (`"<FontWeight> <FontStyle>"`): a weight or style it
//             lacks loads the face a client picks;
//   same:     per family, the faces that measure exactly as an Enum.Font face the tables hold (a family without that
//             weight or style picks a face it has; Montserrat Regular is Gotham's), so r-engine measures them with its table;
//   own:      per family, the faces that measure as none (a face of their own, SourceSansItalic's included: GetTextSize
//             measures it upright), and the table of `tables` each measures with (faces measuring alike share one);
//   tables:   per face of its own, a line's height and each printable ASCII character's width as data/text-advances.json
//             holds an Enum.Font's: a least-squares line `round(a x size + c)` over 23 sizes, a line `floor(height x size)`
//             (a cloud face measuring as a family file's face of its own measures with that file's table).
//
//   R_ENGINE_PARITY_CAPTURE="<command>" node tools/text-faces.mjs [--families <dir>] [--cloud <id,...>]   # capture, then write both
//   node tools/text-faces.mjs --from <outputs.json>                                 # write from a capture's output
//   ... --keep <outputs.json>                                                        # also keep the capture's output there
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(HERE, "..");
const OUT = path.join(REPO, "data", "text-faces.json");
const CLOUD_OUT = path.join(REPO, "data", "text-cloud-faces.json");
const ROOT = "rbxasset://fonts/families/";
const GLYPH_SIZES = [8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20, 22, 24, 26, 28, 32, 36, 40, 48, 56, 64, 72, 100];

function option(name) {
	const index = process.argv.indexOf(name);
	return index > 0 ? process.argv[index + 1] : undefined;
}

function candidates() {
	const enumFaces = JSON.parse(fs.readFileSync(path.join(REPO, "data", "font-enums.json"), "utf8")).fromEnum;
	const families = new Set(Object.values(enumFaces).map(([family]) => family));
	for (const file of [OUT, CLOUD_OUT]) {
		if (fs.existsSync(file)) for (const family of JSON.parse(fs.readFileSync(file, "utf8")).families ?? []) families.add(family);
	}
	const dir = option("--families");
	if (dir) for (const file of fs.readdirSync(dir).filter(file => file.toLowerCase().endsWith(".json"))) families.add(ROOT + file);
	for (const id of option("--cloud")?.split(",") ?? []) {
		if (!/^[1-9][0-9]*$/.test(id)) throw new Error(`text-faces: --cloud takes asset ids, not ${id}`);
		families.add(`rbxassetid://${id}`);
	}
	return [...families].sort();
}

/** The sweep over `families` in a client of its own: the capture's output */
function capture(families) {
	const command = process.env.R_ENGINE_PARITY_CAPTURE;
	if (!command) {
		console.error("text-faces: set R_ENGINE_PARITY_CAPTURE to the parity capture command, or pass --from <outputs.json>");
		process.exit(2);
	}
	const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "r-engine-text-faces-"));
	const input = path.join(scratch, "bodies.json");
	const output = path.join(scratch, "outputs.json");
	const listed = `local Families = { ${families.map(family => JSON.stringify(family)).join(", ")} }\n`;
	fs.writeFileSync(input, JSON.stringify([{ name: "text_faces", body: listed + fs.readFileSync(path.join(HERE, "text-faces.luau"), "utf8") }]));
	const result = spawnSync(`${command} "${input}" "${output}"`, { stdio: "inherit", shell: true, windowsHide: true, cwd: REPO });
	if (result.status !== 0 || !fs.existsSync(output)) {
		console.error(`text-faces: the capture command failed (exit ${result.status})`);
		process.exit(1);
	}
	const captured = JSON.parse(fs.readFileSync(output, "utf8"));
	fs.rmSync(scratch, { recursive: true, force: true });
	const entry = captured.probes?.text_faces;
	if (!entry?.ok) {
		console.error(`text-faces: not captured (${entry ? entry.error : "missing"})`);
		process.exit(1);
	}
	return captured;
}

/** Least-squares `width = a x size + c` (tools of the 2026-10-23 Studio fit: a to 4 decimals, c to 3) */
function fitLine(widths) {
	const n = GLYPH_SIZES.length;
	let sx = 0, sy = 0, sxx = 0, sxy = 0;
	GLYPH_SIZES.forEach((x, index) => {
		const y = widths[index];
		sx += x;
		sy += y;
		sxx += x * x;
		sxy += x * y;
	});
	const a = (n * sxy - sx * sy) / (n * sxx - sx * sx);
	const c = (sy - a * sx) / n;
	return [Math.round(a * 1e4) / 1e4 + 0, Math.round(c * 1e3) / 1e3 + 0];
}

/** A text's width with a table, as text_measure.rs shapes a line without kerning */
function widthOf(table) {
	const mean = [table.a.reduce((s, v) => s + v, 0) / table.a.length, table.c.reduce((s, v) => s + v, 0) / table.c.length];
	return text => size => [...text].reduce((sum, character) => {
		const index = character.codePointAt(0) - 32;
		const [a, c] = index >= 0 && index < 95 ? [table.a[index], table.c[index]] : mean;
		return sum + Math.max(0, Math.floor(a * size + c + 0.5));
	}, 0);
}

function build(lines) {
	const enumFaces = JSON.parse(fs.readFileSync(path.join(REPO, "data", "font-enums.json"), "utf8")).fromEnum;
	const faceOf = Object.fromEntries(Object.entries(enumFaces).map(([name, [family, weight, style]]) => [name, `${family}|${weight} ${style}`]));
	const enumOfFace = Object.fromEntries(Object.entries(faceOf).map(([name, face]) => [face, name]));
	// each Enum.Font face's bounds, and whether the tables (GetTextSize's answers) hold them
	const enums = {};
	for (const line of lines.filter(line => line.startsWith("enum "))) {
		const [head, bounds, size] = line.split(" | ");
		const name = head.slice(5);
		if (!faceOf[name]) throw new Error(`text-faces: ${name} is not in data/font-enums.json`);
		if (bounds.includes("error")) throw new Error(`text-faces: ${name} did not measure: ${line}`);
		enums[name] = { family: faceOf[name].split("|")[0], bounds, held: bounds === size };
	}
	const families = [], missing = [];
	for (const line of lines.filter(line => line.startsWith("family "))) {
		const [head, outcome] = line.split(" | ");
		// (a cloud face that did not download raises another error, "HttpError: ConnectFail": the capture needs the network)
		if (outcome !== "ok" && outcome !== "error Temp read failed.") throw new Error(`text-faces: ${head.slice(7)} did not load: ${outcome}`);
		(outcome === "ok" ? families : missing).push(head.slice(7));
	}
	// a cloud family's name and faces
	const cloud = {};
	for (const line of lines.filter(line => line.startsWith("faces "))) {
		const [head, name, listed] = line.split(" | ");
		cloud[head.slice(6)] = { name, faces: listed.split(",") };
	}
	for (const family of families) {
		if (!family.startsWith("rbxasset://") && !cloud[family]) throw new Error(`text-faces: ${family} has no faces listed`);
	}
	const same = {}, own = {};
	const put = (table, family, face, name) => ((table[family] ??= {})[face] = name);
	const keyOf = (family, weight, style) => `${path.basename(family, ".json")} ${weight} ${style}`;
	// the faces of their own and their tables
	const tables = {}, samples = {}, measured = new Map(), folded = {};
	for (const line of lines.filter(line => line.startsWith("glyphs "))) {
		const [head, heights, rows] = line.split(" | ");
		const [family, weight, style] = head.slice(7).split(" ");
		// (a face measuring in full as one the other capture measured: an alias of it)
		const known = measured.get(`${heights} | ${rows}`);
		if (known) {
			put(own, family, `${weight} ${style}`, known);
			folded[keyOf(family, weight, style)] = known;
			continue;
		}
		const key = keyOf(family, weight, style);
		measured.set(`${heights} | ${rows}`, key);
		put(own, family, `${weight} ${style}`, key);
		const columns = rows.split(";").map(row => row.split(",").map(Number));
		const height = heights.split(",").map(Number);
		if (columns.length !== 95 || columns.some(row => row.length !== GLYPH_SIZES.length) || height.length !== GLYPH_SIZES.length) {
			throw new Error(`text-faces: ${head} has a short table`);
		}
		const fits = columns.map(fitLine);
		tables[key] = { height: height[height.length - 1] / GLYPH_SIZES[GLYPH_SIZES.length - 1], a: fits.map(([a]) => a), c: fits.map(([, c]) => c) };
	}
	for (const line of lines.filter(line => line.startsWith("sample "))) {
		const [head, rows] = line.split(" | ");
		const [family, weight, style] = head.slice(7).split(" ");
		if (!tables[keyOf(family, weight, style)]) continue;
		samples[keyOf(family, weight, style)] = rows.split(";").map(row => row.split("\t")).map(([text, size, x]) => [text, Number(size), Number(x)]);
	}
	// a face measuring in full as one measured before: an Enum.Font face the tables hold, or a face of its own
	for (const line of lines.filter(line => line.startsWith("alias "))) {
		const [head, target] = line.split(" | ");
		const [family, weight, style] = head.slice(6).split(" ");
		if (!target.includes(" ")) {
			if (!enums[target]?.held) throw new Error(`text-faces: ${head} is an alias of ${target}, whose table r-engine does not hold`);
			put(same, family, `${weight} ${style}`, target);
			continue;
		}
		const key = folded[keyOf(...target.split(" "))] ?? keyOf(...target.split(" "));
		if (!tables[key]) throw new Error(`text-faces: ${head} is an alias of ${target}, which has no table`);
		put(own, family, `${weight} ${style}`, key);
	}
	// the other faces measure as an Enum.Font face of their family that the tables hold (a family without the weight or
	// style asked picks a face it has)
	for (const line of lines.filter(line => line.startsWith("face "))) {
		const [head, bounds] = line.split(" | ");
		const [family, weight, style] = head.slice(5).split(" ");
		const face = `${weight} ${style}`;
		if (bounds.includes("error")) throw new Error(`text-faces: ${head} did not measure (a cloud face that did not download: the capture needs the network)`);
		const enumName = enumOfFace[`${family}|${face}`];
		if ((enumName && enums[enumName]?.held) || own[family]?.[face] || same[family]?.[face]) continue;
		const match = Object.entries(enums).find(([, entry]) => entry.held && entry.family === family && entry.bounds === bounds);
		if (!match) throw new Error(`text-faces: ${head} measures as nothing measured`);
		put(same, family, face, match[0]);
	}
	// a table several faces of its family measure with is named after its Regular or Bold face: the face a client measures a
	// weight the family lacks with (Bold from SemiBold up, else Regular, in the style asked, else the other)
	const WEIGHTS = ["Thin", "ExtraLight", "Light", "Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Heavy"];
	const rank = face => {
		const [weight, style] = face.split(" ");
		return (style === "Italic" ? 100 : 0) + WEIGHTS.indexOf(weight);
	};
	const renamed = {};
	for (const key of Object.keys(tables)) {
		const stem = key.split(" ")[0];
		const family = Object.keys(own).find(family => path.basename(family, ".json") === stem);
		const members = Object.keys(own[family]).filter(face => own[family][face] === key).sort((a, b) => rank(a) - rank(b));
		const named = members.find(face => /^(Regular|Bold) /.test(face));
		renamed[key] = named ? `${stem} ${named}` : key;
	}
	for (const [key, name] of Object.entries(renamed)) {
		if (name === key) continue;
		if (tables[name]) throw new Error(`text-faces: two tables named ${name}`);
		tables[name] = tables[key];
		delete tables[key];
		if (samples[key]) {
			samples[name] = samples[key];
			delete samples[key];
		}
	}
	for (const faces of Object.values(own)) for (const face of Object.keys(faces)) faces[face] = renamed[faces[face]];
	// how well the tables read the sample strings (as data/text-advances.json reads 76 % of Studio's)
	let exact = 0, total = 0, error = 0;
	for (const [key, rows] of Object.entries(samples)) {
		const measure = widthOf(tables[key]);
		for (const [text, size, x] of rows) {
			const got = measure(text)(size);
			total += 1;
			exact += got === x;
			error += Math.abs(got - x);
		}
	}
	// families by name, their faces as the probe walks them (Normal then Italic, each from Thin to Heavy)
	const faces = entries => Object.fromEntries(Object.keys(entries).sort((a, b) => rank(a) - rank(b)).map(face => [face, entries[face]]));
	const sorted = table => Object.fromEntries(Object.keys(table).sort().map(family => [family, faces(table[family])]));
	const clouds = Object.fromEntries(Object.keys(cloud).sort().map(family => [family, cloud[family]]));
	return { families: families.sort(), missing, cloud: clouds, same: sorted(same), own: sorted(own), tables: Object.fromEntries(Object.keys(tables).sort().map(key => [key, tables[key]])), fit: { exact, total, error } };
}

/** JSON with each table on a line of its own */
function write(table) {
	const lines = ["{"];
	const entries = Object.entries(table);
	entries.forEach(([key, value], index) => {
		const comma = index + 1 < entries.length ? "," : "";
		if (key !== "tables") {
			lines.push(`\t${JSON.stringify(key)}: ${JSON.stringify(value, null, "\t").replace(/\n/g, "\n\t")}${comma}`);
			return;
		}
		const rows = Object.entries(value).map(([name, entry]) => `\t\t${JSON.stringify(name)}: ${JSON.stringify(entry)}`);
		lines.push(`\t"tables": {\n${rows.join(",\n")}\n\t}${comma}`);
	});
	lines.push("}");
	return lines.join("\n") + "\n";
}

function main() {
	const from = option("--from");
	let captured;
	if (from) captured = JSON.parse(fs.readFileSync(from, "utf8"));
	else {
		// the family files, then the cloud families, each in a client of their own: a client that loaded every face of the family
		// files refuses more ("Too many fonts loaded")
		const families = candidates();
		const parts = [families.filter(family => family.startsWith("rbxasset://")), families.filter(family => !family.startsWith("rbxasset://"))]
			.filter(part => part.length)
			.map(capture);
		captured = parts[0];
		captured.probes.text_faces.lines = parts.flatMap(part => part.probes.text_faces.lines);
	}
	const keep = option("--keep");
	if (keep) fs.writeFileSync(keep, JSON.stringify(captured));
	const entry = captured.probes?.text_faces;
	if (!entry?.ok) {
		console.error(`text-faces: not captured (${entry ? entry.error : "missing"})`);
		process.exit(1);
	}
	const { families, missing, cloud, same, own, tables, fit } = build(entry.lines);
	const header = { engine: entry.engine || captured.engine || "unknown", captured: captured.date || "unknown" };
	// the family files and the cloud families apart; a table a family file's face measures with stays with the family files
	const isFile = family => family.startsWith("rbxasset://");
	const part = (table, files) => Object.fromEntries(Object.entries(table).filter(([family]) => isFile(family) === files));
	const fileTables = new Set(Object.values(part(own, true)).flatMap(Object.values));
	const tablesOf = files => Object.fromEntries(Object.entries(tables).filter(([name]) => fileTables.has(name) === files));
	const fileTable = { ...header, families: families.filter(isFile), same: part(same, true), own: part(own, true), tables: tablesOf(true) };
	const cloudTable = { ...header, families: families.filter(family => !isFile(family)), cloud, same: part(same, false), own: part(own, false), tables: tablesOf(false) };
	fs.writeFileSync(OUT, write(fileTable));
	if (cloudTable.families.length) fs.writeFileSync(CLOUD_OUT, write(cloudTable));
	const count = name => [fileTable, cloudTable].reduce((sum, table) => sum + Object.values(table[name]).reduce((sum, faces) => sum + Object.keys(faces).length, 0), 0);
	console.log(`text-faces: ${fileTable.families.length} family files and ${cloudTable.families.length} cloud families (${missing.length} tried a client lacks: ${missing.join(", ") || "none"}); ${count("same")} faces measure as an Enum.Font face, ${count("own")} as faces of their own (${Object.keys(tables).length} tables; the samples read ${fit.exact} of ${fit.total} exactly, mean ${(fit.error / Math.max(1, fit.total)).toFixed(2)} px) (${header.engine}, ${header.captured})`);
}

main();
