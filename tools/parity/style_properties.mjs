// Writes probes/style_properties.luau: for each class, every property a game script may write (data/reflection.json) gets a value
// that differs from the default; the probe styles one instance of each class with all of them and prints which ones GetStyled
// reports. Run it again after a new API dump:
//
//   node tools/parity/style_properties.mjs tools/parity/probes/style_properties.luau data/reflection.json
import fs from "node:fs";
const r = JSON.parse(fs.readFileSync(process.argv[3] || "reflection.json", "utf8"));
const by = Object.fromEntries(r.classes.map(c => [c.name, c]));
const enums = Object.fromEntries(Object.values(r.enums).map(e => [e.name, e]));
const CLASSES = ["Frame", "TextLabel", "TextButton", "TextBox", "ImageLabel", "ImageButton", "ScrollingFrame", "ViewportFrame", "CanvasGroup", "VideoFrame",
	"ScreenGui", "SurfaceGui", "BillboardGui", "UICorner", "UIStroke", "UIGradient", "UIPadding", "UIScale", "UIListLayout", "UIGridLayout", "UIPageLayout",
	"UITableLayout", "UIAspectRatioConstraint", "UISizeConstraint", "UITextSizeConstraint", "UIFlexItem", "UIDragDetector", "UIShadow", "UIBlur", "Path2D",
	"SelectionBox", "BoxHandleAdornment", "Part", "PointLight", "NumberValue", "Folder", "Highlight", "Sound", "StyleRule", "StyleLink"];
function props(name) {
	const out = []; const seen = new Set();
	for (let c = by[name]; c; c = by[c.superclass]) for (const p of c.properties) {
		if (seen.has(p.name)) continue; seen.add(p.name);
		if (!p.permits || p.permits.Write === undefined || p.permits.Read === undefined) continue;
		if (/RobloxScript|Plugin|LocalUser/.test(p.permits.Write)) continue;
		out.push({ name: p.name, type: p.type, owner: c.name, def: by[name].defaults?.[p.name] });
	}
	return out;
}
function value(p) {
	const t = p.type.script, d = p.def;
	switch (t) {
		case "number": { const v = typeof d === "number" ? d : 0; return String(v === 0 ? 3 : v === 1 ? 2 : Math.round(v) + 3); }
		case "boolean": return d === true ? "false" : "true";
		case "string": return `"zz"`;
		case "Color3": return "Color3.fromRGB(11, 22, 33)";
		case "UDim2": return "UDim2.fromOffset(7, 8)";
		case "UDim": return "UDim.new(0, 3)";
		case "Vector2": return "Vector2.new(3, 4)";
		case "Vector3": return "Vector3.new(3, 4, 5)";
		case "CFrame": return "CFrame.new(1, 2, 3)";
		case "Rect": return "Rect.new(1, 2, 3, 4)";
		case "NumberRange": return "NumberRange.new(2, 3)";
		case "NumberSequence": return "NumberSequence.new(0.25)";
		case "ColorSequence": return "ColorSequence.new(Color3.fromRGB(11, 22, 33))";
		case "BrickColor": return "BrickColor.new(\"Bright red\")";
		case "Font": return "Font.new(\"rbxasset://fonts/families/Arial.json\", Enum.FontWeight.Bold)";
		case "Content": return "Content.fromUri(\"rbxassetid://77\")";
		case "EnumItem": {
			const e = enums[p.type.enum]; if (!e) return null;
			const cur = d && d.n; const item = e.items.find(i => i.name !== cur); if (!item) return null;
			return `Enum.${p.type.enum}.${item.name}`;
		}
	}
	return null;
}
const rows = [];
for (const c of CLASSES) {
	if (!by[c]) { console.error("no class", c); continue; }
	const list = [];
	for (const p of props(c)) { const v = value(p); if (v) list.push(`{ "${p.name}", ${v} }`); }
	rows.push(`\t{ "${c}", {\n\t\t${list.join(",\n\t\t")}\n\t} },`);
}
const template = fs.readFileSync(new URL("style_properties.template.luau", import.meta.url), "utf8");
fs.writeFileSync(process.argv[2] || "style_properties.luau", template.replace("--ROWS--", rows.join("\n")));
console.log("rows", rows.length);
