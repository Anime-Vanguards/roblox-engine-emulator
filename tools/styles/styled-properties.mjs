// Writes data/styled-properties.txt, the properties a style styles on each class, from a capture of the client's own lists:
// ReflectionService:GetStyledPropertyNames(class) for every class, printed one class a line as "styled <Class> <A>,<B>,...".
// That member needs identity 8, so the capture runs in a session at that identity (a game script cannot call it). Run it again
// after a new client:
//
//   node tools/styles/styled-properties.mjs <capture.txt> data/styled-properties.txt
import fs from "node:fs";

const [from, to = "data/styled-properties.txt"] = process.argv.slice(2);
if (!from) {
	console.error("usage: node tools/styles/styled-properties.mjs <capture.txt> [data/styled-properties.txt]");
	process.exit(2);
}
const text = fs.readFileSync(from, "utf8");
const engine = text.split(/\r?\n/).find(line => line.startsWith("# engine:")) || "# engine: unknown";
const rows = [];
for (const line of text.split(/\r?\n/)) {
	const match = /^styled (\S+) (\S+)$/.exec(line);
	if (match) rows.push(`${match[1]} ${match[2].split(",").sort().join(",")}`);
}
if (!rows.length) {
	console.error(`styled-properties: no "styled <Class> <names>" lines in ${from}`);
	process.exit(1);
}
rows.sort();
const header = [
	"# The properties a style sets on each class: ReflectionService:GetStyledPropertyNames(class), every class that has some, one a line",
	"# (a class not listed takes its nearest listed superclass's; one with none listed has none). Written by tools/styles/styled-properties.mjs.",
	engine,
];
fs.writeFileSync(to, [...header, ...rows].join("\n") + "\n");
console.log(`styled-properties: ${rows.length} classes`);
