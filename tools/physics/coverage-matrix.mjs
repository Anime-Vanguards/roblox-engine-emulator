#!/usr/bin/env node
// The physics coverage matrix: every physics-affecting thing a game can touch (a cell), and the scored scenes that
// exercise each one, with how many of those are exact on the board. The parity page shows it under the Next Generation
// physics category (tools/parity-page/collect.mjs); the command line reads any board run.mjs wrote:
//
//   node tools/physics/coverage-matrix.mjs <scoreboard.json> [--md <out.md>] [--json <out.json>]
//
// Cells are text detectors over a scene's Luau: its header, its description line and the part after its first scheduled
// edit (PH.at or :Connect). They over-count rather than miss (a word in a comment counts the scene). Class cells come
// from data/reflection.json, so a physics class this list forgets still gets a cell. A cell's level is graded on its
// targeted scenes (FUZZ composites copy their base scenes, so they are counted but not graded): 0, thin (1 or 2) or
// covered (3 or more). Terrain and CSG are parked by the owner, as are the controllers that act only in terrain water.
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

// The groups, in the order the page shows them.
export const GROUPS = ['Part classes', 'Constraints', 'Legacy movers', 'Joint instances', 'Controllers', 'Shapes', 'Part properties',
	'Runtime writes', 'Joints', 'Scale', 'Environment', 'Game idioms'];

// Every scene file under tools/physics/scenarios, as { name, text }, sorted by name.
export function readScenes(root = ROOT) {
	const dir = join(root, 'tools/physics/scenarios');
	const out = [];
	const walk = (d) => {
		for (const e of readdirSync(d, { withFileTypes: true })) {
			const p = join(d, e.name);
			if (e.isDirectory()) walk(p);
			else if (e.name.endsWith('.luau')) out.push({ name: relative(dir, p).replace(/\\/g, '/').replace(/\.luau$/, ''), text: readFileSync(p, 'utf8') });
		}
	};
	walk(dir);
	return out.filter((s) => s.text.startsWith('-- physics:')).sort((a, b) => (a.name < b.name ? -1 : a.name > b.name ? 1 : 0));
}

export function readReflection(root = ROOT) {
	return JSON.parse(readFileSync(join(root, 'data/reflection.json'), 'utf8'));
}

// The cells: [{ group, label, test(scene), parked?, legacy? }]. A scene here is { name, text, header, about, runtime }.
function cells(reflection) {
	const list = [];
	const cell = (group, label, test, extra = {}) => list.push({ group, label, test, ...extra });
	const has = (re) => (s) => re.test(s.text);
	const run = (re) => (s) => re.test(s.runtime);
	const all = (...ts) => (s) => ts.every((t) => t(s));
	const any = (...ts) => (s) => ts.some((t) => t(s));
	const tag = (re) => (s) => re.test(s.header);
	const idiom = (re) => (s) => re.test(s.about);

	// Classes from the reflection data.
	const classes = Array.isArray(reflection.classes) ? reflection.classes : Object.entries(reflection.classes).map(([name, c]) => ({ name, ...c }));
	const byName = new Map(classes.map((c) => [c.name, c]));
	const ancestors = (n) => { const out = []; for (let c = byName.get(n); c?.superclass; c = byName.get(c.superclass)) out.push(c.superclass); return out; };
	const family = (root) => classes.map((c) => c.name).filter((n) => ancestors(n).includes(root)).sort();
	const parked = new Set(['Terrain', 'UnionOperation', 'IntersectOperation', 'NegateOperation', 'SwimController', 'BuoyancySensor']);
	// (abstract base classes: no scene can create one; SlidingBallConstraint is Cylindrical's and Prismatic's base)
	const abstract = new Set(['FormFactorPart', 'TriangleMeshPart', 'ManualSurfaceJointInstance', 'DynamicRotate', 'BasePart', 'PartOperation', 'SlidingBallConstraint']);
	const legacy = new Set(['Platform', 'SkateboardPlatform', 'FlagStand', 'Glue', 'ManualGlue', 'ManualWeld', 'Snap', 'Rotate', 'RotateP', 'RotateV', 'VelocityMotor', 'Motor']);
	// A class counts when its name appears as a string literal (Instance.new("X"), ClassName = "X", a list of class names)
	// but not as a part's Name. Names that are also common part names or enum strings count only through Instance.new or
	// ClassName.
	const ambiguous = new Set(['Platform', 'Seat', 'Plane', 'Weld', 'Motor', 'Rotate', 'Snap', 'Glue', 'SpawnLocation']);
	const word = (n) => (n === 'MeshPart' ? /"MeshPart"|CreateMeshPartAsync/
		: ambiguous.has(n) ? new RegExp(`Instance\\.new\\("${n}"\\)|ClassName\\s*=\\s*"${n}"`)
			: new RegExp(`(?<!(?:^|[^A-Za-z])Name\\s*=\\s*)"${n}"`));
	// (legacy: on the list above or deprecated in the API, as Plane is for PlaneConstraint)
	const flags = (n) => ({ parked: parked.has(n), legacy: legacy.has(n) || byName.get(n)?.display?.DeprecationMessage !== undefined });
	// (a class a script cannot create, such as Platform, is out of scope unless it is parked, as Terrain is; reflection
	// data without permits keeps every class)
	const inScope = (n) => !abstract.has(n) && (parked.has(n) || !byName.get(n)?.permits || byName.get(n).permits.New !== undefined);
	for (const n of family('BasePart').filter((n) => n !== 'Part' && inScope(n))) cell('Part classes', n, has(word(n)), flags(n));
	for (const n of [...family('Constraint').filter(inScope), 'WeldConstraint', 'NoCollisionConstraint']) cell('Constraints', n, has(word(n)), flags(n));
	for (const n of family('BodyMover').filter(inScope)) cell('Legacy movers', n, has(word(n)), flags(n));
	for (const n of family('JointInstance').filter(inScope)) cell('Joint instances', n, has(n === 'Weld' ? /Instance\.new\("Weld"\)|ClassName = "Weld"|"Weld"/ : word(n)), flags(n));
	for (const n of ['ControllerManager', ...family('ControllerBase'), 'ControllerPartSensor', 'BuoyancySensor'].filter(inScope)) cell('Controllers', n, has(word(n)), flags(n));

	// Shapes and sizes.
	cell('Shapes', 'Block (Part, default shape)', has(/PH\.part\(|Instance\.new\("Part"\)|PartType\.Block|"Block"/));
	cell('Shapes', 'Ball', has(/PartType\.Ball|"Ball"/));
	cell('Shapes', 'Cylinder', has(/PartType\.Cylinder|"Cylinder"/));
	cell('Shapes', 'Wedge', has(/WedgePart|"Wedge"/));
	cell('Shapes', 'CornerWedge', has(/CornerWedgePart/));
	cell('Shapes', 'MeshPart (collision fidelity)', has(/MeshPart|CollisionFidelity/));
	const sizes = (s) => [...s.text.matchAll(/(?:Size\s*=\s*|part\([^)]*?)(?:V|Vector3\.new)\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*\)/g)].map((m) => [+m[1], +m[2], +m[3]]);
	cell('Shapes', 'tiny part (every side < 0.1)', (s) => sizes(s).some((v) => v.every((x) => x > 0 && x < 0.1)));
	cell('Shapes', 'thin part (one side ≤ 0.05, another ≥ 1)', (s) => sizes(s).some((v) => Math.min(...v) > 0 && Math.min(...v) <= 0.05 && Math.max(...v) >= 1));
	const sizeOf = (str) => { const m = str.match(/(?:V|Vector3\.new)\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*\)/); return m ? [+m[1], +m[2], +m[3]] : null; };
	const big = (v) => v && Math.max(...v) >= 100;
	cell('Shapes', 'huge unanchored part (a side ≥ 100)', (s) => {
		for (const m of s.text.matchAll(/PH\.part\(\{([\s\S]*?)\}\)/g)) { const size = m[1].match(/Size\s*=\s*([^\n]*)/); if (size && big(sizeOf(size[1])) && !/Anchored\s*=\s*true/.test(m[1])) return true; }
		for (const m of s.text.matchAll(/(\w+)\.Size\s*=\s*([^\n]*)/g)) {
			if (!big(sizeOf(m[2]))) continue;
			const decl = s.text.match(new RegExp(`local ${m[1]} = PH\\.part\\(\\{([^}]*)\\}`));
			if (decl && !/Anchored\s*=\s*true/.test(decl[1]) && !new RegExp(`${m[1]}\\.Anchored\\s*=\\s*true`).test(s.text)) return true;
		}
		for (const m of s.text.matchAll(/part\("[^"]*",[^\n]*?,\s*((?:V|Vector3\.new)\([^)]*\)),\s*(true|false)/g)) if (big(sizeOf(m[1])) && m[2] === 'false') return true;
		return false;
	});
	cell('Shapes', 'non-uniform scale on a ball or cylinder', all(has(/PartType\.(Ball|Cylinder)|"(Ball|Cylinder)"/), (s) => sizes(s).some((v) => new Set(v).size > 1)));

	// Part properties.
	cell('Part properties', 'CustomPhysicalProperties density', has(/PhysicalProperties\.new\(\s*[\d.]/));
	cell('Part properties', 'friction / elasticity (3+ args)', has(/PhysicalProperties\.new\(\s*[^,()]+,[^,()]+,[^,()]+/));
	cell('Part properties', 'FrictionWeight / ElasticityWeight (5 args)', has(/PhysicalProperties\.new\(\s*[^,()]+,[^,()]+,[^,()]+,[^,()]+,[^,()]+\)/));
	cell('Part properties', 'Material physics (no custom properties)', has(/Material\s*=\s*Enum\.Material\.(?!Plastic|SmoothPlastic|Neon)\w+/));
	cell('Part properties', 'Massless', has(/Massless/));
	cell('Part properties', 'RootPriority', has(/RootPriority/));
	cell('Part properties', 'CanCollide false', has(/CanCollide\s*=\s*false|, false\)$/m));
	cell('Part properties', 'CanCollide toggled at runtime', run(/\.CanCollide\s*=/));
	cell('Part properties', 'CanTouch', has(/CanTouch/));
	cell('Part properties', 'CanQuery', has(/CanQuery/));
	cell('Part properties', 'CollisionGroups', has(/CollisionGroup|RegisterCollisionGroup|CollisionGroupSetCollidable/));
	cell('Part properties', 'Anchored toggled at runtime', run(/\.Anchored\s*=/));
	cell('Part properties', 'Size written at runtime', run(/\.Size\s*=/));
	cell('Part properties', 'CustomPhysicalProperties written at runtime', run(/CustomPhysicalProperties\s*=/));
	cell('Part properties', 'EnableFluidForces', has(/EnableFluidForces/));

	// Runtime writes.
	cell('Runtime writes', 'CFrame write', run(/\.CFrame\s*=/));
	cell('Runtime writes', 'Position / Orientation write', run(/\.(Position|Orientation|Rotation)\s*=/));
	cell('Runtime writes', 'PivotTo / SetPrimaryPartCFrame', run(/PivotTo|SetPrimaryPartCFrame/));
	cell('Runtime writes', 'MoveTo / TranslateBy (Model)', run(/:MoveTo\(|TranslateBy/));
	cell('Runtime writes', 'BulkMoveTo', has(/BulkMoveTo/));
	cell('Runtime writes', 'AssemblyLinearVelocity write', has(/AssemblyLinearVelocity\s*=/));
	cell('Runtime writes', 'AssemblyAngularVelocity write', has(/AssemblyAngularVelocity\s*=/));
	cell('Runtime writes', 'legacy Velocity / RotVelocity write', has(/\.(Velocity|RotVelocity)\s*=(?!.*BodyVelocity)/));
	cell('Runtime writes', 'ApplyImpulse', has(/ApplyImpulse\(/));
	cell('Runtime writes', 'ApplyImpulseAtPosition', has(/ApplyImpulseAtPosition/));
	cell('Runtime writes', 'ApplyAngularImpulse', has(/ApplyAngularImpulse/));
	cell('Runtime writes', 'part created at runtime', run(/PH\.part\(|Instance\.new\("(Part|WedgePart|MeshPart|TrussPart)"\)|:Clone\(\)/));
	cell('Runtime writes', 'part destroyed / unparented at runtime', run(/:Destroy\(\)|\.Parent\s*=\s*nil|Debris/));
	cell('Runtime writes', 'reparented between models at runtime', run(/\.Parent\s*=\s*(?!nil)\w/));

	// Joints at runtime. (RigidConstraint's DestructionEnabled is not in the API this Studio exposes, so it has no cell.)
	cell('Joints', 'weld made at runtime', run(/Instance\.new\("(Weld|WeldConstraint|Motor6D|RigidConstraint)"\)|weld\(/));
	cell('Joints', 'joint destroyed / disabled at runtime', all(has(/Weld|Motor6D|Constraint/), run(/:Destroy\(\)|\.Enabled\s*=\s*false|\.Part[01]\s*=\s*nil|BreakJoints/)));
	cell('Joints', 'joint re-enabled / Part0/1 rewired at runtime', run(/\.Enabled\s*=\s*true|\.Part[01]\s*=\s*(?!nil)\w|\.Attachment[01]\s*=/));
	cell('Joints', 'C0 / C1 written at runtime', run(/\.C[01]\s*=/));
	cell('Joints', 'Motor6D.Transform / DesiredAngle', has(/\.Transform\s*=|DesiredAngle/));
	cell('Joints', 'BreakJoints / BreakJointsOnDeath', has(/BreakJoints/));
	cell('Joints', 'attachment moved at runtime', run(/(?:Attachment\w*|\ba[01]|\bat\w*)\.(CFrame|Position|WorldPosition|Axis)\s*=/));
	cell('Joints', 'hinge motor', all(has(/HingeConstraint/), has(/ActuatorType\.Motor/)));
	cell('Joints', 'hinge servo', all(has(/HingeConstraint/), has(/ActuatorType\.Servo/)));
	cell('Joints', 'prismatic / cylindrical actuator', all(has(/PrismaticConstraint|CylindricalConstraint/), has(/ActuatorType\.(Motor|Servo)/)));
	cell('Joints', 'limits reached (LimitsEnabled)', has(/LimitsEnabled\s*=\s*true/));
	cell('Joints', 'ball socket twist limits', has(/TwistLimitsEnabled/));
	cell('Joints', 'spring at MaxForce', all(has(/SpringConstraint/), has(/MaxForce/)));
	cell('Joints', 'rope winch (WinchEnabled)', has(/Winch/));
	cell('Joints', 'closed loop (four-bar / parallel)', has(/closed-loop|four-bar|parallel link|Coupler/i));
	cell('Joints', 'long chain (10+ links)', (s) => /chain/i.test(s.text) && /for \w+ = \d+, (?:[1-9]\d|\d{3,})/.test(s.text));

	// Scale.
	cell('Scale', 'large mass ratio (density ≤ 0.05 or ≥ 20, or a 50x size gap)', (s) => /PhysicalProperties\.new\(\s*(0\.0[0-5]\d*|[2-9]\d(?:\.\d+)?|\d{3,})\s*[,)]/.test(s.text) || /mass[- ]?ratio|ratio/i.test(s.header));
	cell('Scale', 'high speed (≥ 200 stud/s write)', has(/(?:AssemblyLinearVelocity|Velocity)\s*=\s*(?:V|Vector3\.new)\([^)]*?-?(?:[2-9]\d{2}|\d{4,})(?:\.\d+)?\b/));
	cell('Scale', 'tunnelling (fast thin pass)', any(tag(/tunnel/i), idiom(/tunnel/i)));
	cell('Scale', 'pile of 50+ bodies', (s) => (/for \w+ = \d+, (?:[5-9]\d|\d{3,})\b/.test(s.text) && /PH\.part|Instance\.new\("Part"\)|part\(/.test(s.text)) || /pile|crowd/i.test(s.header));
	cell('Scale', 'far from origin (≥ 10,000 studs)', has(/(?:V|Vector3\.new|CFrame\.new)\(\s*-?\d{5,}/));

	// Environment and engine.
	cell('Environment', 'sleep and wake', any(tag(/sleep|awake|wake/), has(/NetworkIsSleeping|GetNumAwakeParts/)));
	cell('Environment', 'SetNetworkOwner / auto ownership', has(/SetNetworkOwner/));
	cell('Environment', 'client context', tag(/context=client/));
	cell('Environment', 'loopback (server + client)', tag(/context=loopback|loopback/));
	cell('Environment', 'Humanoid', has(/Humanoid\b/));
	cell('Environment', 'Humanoid on a moving platform', all(has(/Humanoid\b/), has(/[Pp]latform|conveyor|elevator/)));
	cell('Environment', 'Humanoid on a Seat / VehicleSeat', all(has(/Humanoid\b/), has(/\bSeat\b|VehicleSeat|:Sit\(/)));
	cell('Environment', 'Explosion', has(/"Explosion"|\bExplosion\b/));
	cell('Environment', 'fluid forces / wind / buoyancy', has(/FluidForces|AirDensity|GlobalWind|Buoyancy/));
	cell('Environment', 'non-default gravity', has(/Gravity\s*=\s*(?!196\.2\b)[-\d]/));
	cell('Environment', 'gravity changed at runtime', run(/Gravity\s*=/));
	cell('Environment', 'zero gravity', has(/Gravity\s*=\s*0\b/));
	cell('Environment', 'PhysicsSteppingMethod', has(/PhysicsSteppingMethod|stepping/i));
	cell('Environment', 'FallenPartsDestroyHeight', has(/FallenPartsDestroyHeight|destroy-height/));
	cell('Environment', 'TouchesUseCollisionGroups', has(/TouchesUseCollisionGroups|touchgroups/i));
	cell('Environment', 'Touched / TouchEnded events', has(/\.Touched|TouchEnded/));
	cell('Environment', 'spatial queries on moving parts (GetTouchingParts, overlap)', has(/GetTouchingParts|GetPartsInPart|GetPartBoundsInBox|GetPartBoundsInRadius|Raycast|Blockcast|Spherecast|Shapecast/));
	cell('Environment', 'streaming (ReplicationFocus, StreamingEnabled)', has(/Streaming|ReplicationFocus/));

	// Game idioms: matched on the scene's name, its header tags or its description line only, so a scene counts when it
	// was written as that idiom (a hinge-motor probe that mentions a wheel does not count as a car).
	cell('Game idioms', 'car / kart on hinge motors', all(idiom(/\b(car|kart|vehicle|buggy|truck)s?\b/i), has(/HingeConstraint|VehicleSeat/)));
	cell('Game idioms', 'car with spring suspension', all(idiom(/\b(car|kart|vehicle|suspension|buggy|truck)s?\b/i), has(/SpringConstraint/)));
	cell('Game idioms', 'door on a hinge', all(idiom(/\bdoors?\b|trapdoor|gate/i), has(/HingeConstraint/)));
	cell('Game idioms', 'elevator / lift platform', idiom(/elevator|\blift\b|hoist/i));
	cell('Game idioms', 'moving platform carrying parts or players', idiom(/moving[- ]platform|platform[- ](course|rider|carry)|ferry|kinematic platform|cframe-platform/i));
	cell('Game idioms', 'conveyor', idiom(/conveyor|\bbelt\b/i));
	cell('Game idioms', 'ragdoll', idiom(/ragdoll/i));
	cell('Game idioms', 'projectile (thrown / launched part)', idiom(/projectile|bullet|arrow|rocket|grenade|cannon|\bthrow|launch/i));
	cell('Game idioms', 'debris VFX (short-lived pieces)', idiom(/debris|shard|shatter|\bburst|chunk|rubble/i));
	cell('Game idioms', 'cutscene prop', idiom(/cutscene/i));
	cell('Game idioms', 'swinging / rope bridge', idiom(/bridge|\bswing/i));
	cell('Game idioms', 'trampoline / bounce pad', idiom(/trampoline|bounce[- ]pad|jump[- ]pad|launch[- ]pad/i));
	cell('Game idioms', 'pickup / collectible physics', idiom(/pickup|coin|\borb\b|loot|collectible/i));
	cell('Game idioms', 'obby spinner / pendulum / kill brick', idiom(/obby|spinner|pendulum|kill[- ]brick/i));
	cell('Game idioms', 'tool / held item (welded to a hand)', idiom(/\btool\b|held|grab|handoff|carry|accessor/i));
	cell('Game idioms', 'character knockback / fling', idiom(/knockback|fling/i));
	cell('Game idioms', 'stacked crates / tower collapse', idiom(/stack|tower|crate|jenga|domino/i));
	cell('Game idioms', 'Humanoid climbing a truss or ladder', all(has(/Humanoid/), has(/TrussPart|Climbing|ladder/i)));
	cell('Game idioms', 'Seat / VehicleSeat driving', has(/VehicleSeat|\bThrottle\b|\bSteer\b/));
	cell('Game idioms', 'wrecking ball / weight on a rope', all(has(/RopeConstraint|RodConstraint/), idiom(/wreck|pendulum|swing|crane|winch/i)));
	cell('Game idioms', 'turret / aim (AlignOrientation tracking a target)', all(has(/AlignOrientation/), idiom(/turret|aim|look|track/i)));
	cell('Game idioms', 'physics puzzle (button, seesaw, scale)', idiom(/seesaw|button|lever|scale-pan|balance/i));
	return list;
}

const byText = (a, b) => (a < b ? -1 : a > b ? 1 : 0);

// The NextGen profile boards: each expected/nextgen-<setting>-streaming-<...>/ folder (a pinned startup profile, such
// as streaming at 256 studs or touch groups on) as { board, scenes }, the scenes it holds truth for, sorted by board.
export function profileBoards(root = ROOT) {
	const dir = join(root, 'tools/physics/expected');
	const out = [];
	for (const e of readdirSync(dir, { withFileTypes: true })) {
		if (!e.isDirectory() || !/^nextgen-(enabled|default|disabled)-streaming-/.test(e.name)) continue;
		const scenes = [];
		const walk = (d) => {
			for (const f of readdirSync(d, { withFileTypes: true })) {
				const p = join(d, f.name);
				if (f.isDirectory()) walk(p);
				else if (f.name.endsWith('.json')) scenes.push(relative(join(dir, e.name), p).replace(/\\/g, '/').replace(/\.json$/, ''));
			}
		};
		walk(join(dir, e.name));
		if (scenes.length) out.push({ board: profileLabel(e.name), scenes: scenes.sort(byText) });
	}
	return out.sort((a, b) => byText(a.board, b.board));
}

// A profile folder's name for people: what differs from the page's own board (NextGen enabled, streaming off), as
// tools/physics/solver.mjs names the folder: nextgen-<setting>-streaming-<radius|off>, then -<name>-<value> pairs.
// nextgen-enabled-streaming-256 is "streaming 256", nextgen-enabled-streaming-off-fluid-experimental "fluid forces
// Experimental". A pair it does not know keeps its own words.
export function profileLabel(folder) {
	const m = /^nextgen-(enabled|default|disabled)-streaming-([a-z0-9]+)((?:-[a-z]+-[a-z0-9]+)*)$/.exec(folder);
	if (!m) return folder;
	const cap = (s) => s[0].toUpperCase() + s.slice(1);
	const names = { stepping: (v) => `stepping ${cap(v)}`, touchgroups: (v) => `touch groups ${v}`, fluid: (v) => `fluid forces ${cap(v)}` };
	const parts = [];
	if (m[1] !== 'enabled') parts.push(`NextGen ${cap(m[1])}`);
	if (m[2] !== 'off') parts.push(`streaming ${m[2]}`);
	for (const [, name, value] of m[3].matchAll(/-([a-z]+)-([a-z0-9]+)/g)) parts.push(names[name] ? names[name](value) : `${name} ${value}`);
	return parts.length ? parts.join(', ') : 'NextGen enabled, streaming off';
}

// The matrix for scenes ({ name, text }) and the boards that score them. A board is { board, rows } (rows are
// { name, status, timeCoverage }), counted; or { board, scenes } (names only), a board this page does not show, which
// counts nothing and only notes the cells it would add to. A plain array of rows is one counted board. Only a scene
// with a counted row counts; when two counted boards score a scene, the first one's row is used. exact = status
// "exact"; matched = exact or within-spread over a full run (the page's and regressions.mjs's match rule). Cells come in
// GROUPS order, then by label. `scenes` lists the counted scenes' names, sorted; a cell's `scenes` are indices into it,
// ascending (the names would repeat thousands of times). A cell at 0 or thin that boards not counted here would add
// scenes to has `elsewhere`: { boards, scenes }, both sorted names, so the page can tell untested from tested elsewhere.
export function coverageMatrix(scenes, boards, reflection) {
	const list = boards.length && !Object.hasOwn(boards[0], 'board') ? [{ board: 'default', rows: boards }] : boards;
	const scored = new Map();
	for (const b of list.filter((b) => b.rows)) for (const r of b.rows) if (!scored.has(r.name)) scored.set(r.name, r);
	const outside = new Map();
	for (const b of list.filter((b) => !b.rows)) for (const n of b.scenes) if (!scored.has(n)) outside.set(n, [...(outside.get(n) ?? []), b.board]);
	const prepare = (s) => {
		const lines = s.text.split(/\r?\n/, 2);
		const at = s.text.search(/PH\.at\(|:Connect\(/);
		return { name: s.name, text: s.text, header: lines[0], about: `${s.name} ${lines[0].replace(/^.*?tags=/, '')} ${lines[1] ?? ''}`, runtime: at < 0 ? '' : s.text.slice(at) };
	};
	const prepared = scenes.filter((s) => scored.has(s.name)).map(prepare).sort((a, b) => byText(a.name, b.name));
	const others = scenes.filter((s) => outside.has(s.name)).map(prepare).sort((a, b) => byText(a.name, b.name));
	const index = new Map(prepared.map((s, i) => [s.name, i]));
	const out = cells(reflection).map((c) => {
		const hits = prepared.filter((s) => c.test(s)).map((s) => s.name);
		const targeted = hits.filter((n) => !n.startsWith('fuzz'));
		const exact = hits.filter((n) => scored.get(n).status === 'exact');
		const matched = hits.filter((n) => { const r = scored.get(n); return r.timeCoverage !== 'partial' && (r.status === 'exact' || r.status === 'within-spread'); });
		const level = c.parked ? 'parked' : targeted.length === 0 ? '0' : targeted.length <= 2 ? 'thin' : 'covered';
		const cellOut = { group: c.group, cell: c.label, level, legacy: !!c.legacy, scenes: hits.map((n) => index.get(n)), targeted: targeted.length, exact: exact.length, matched: matched.length };
		const away = others.filter((s) => c.test(s)).map((s) => s.name);
		if (away.length && (level === '0' || level === 'thin')) cellOut.elsewhere = { boards: [...new Set(away.flatMap((n) => outside.get(n)))].sort(byText), scenes: away };
		return cellOut;
	});
	out.sort((a, b) => GROUPS.indexOf(a.group) - GROUPS.indexOf(b.group) || byText(a.cell, b.cell));
	const count = (level) => out.filter((c) => c.level === level).length;
	const graded = out.filter((c) => c.level !== 'parked');
	return {
		summary: { scenes: prepared.length, cells: out.length, graded: graded.length, zero: count('0'), thin: count('thin'), covered: count('covered'), parked: count('parked'),
			withExact: graded.filter((c) => c.exact > 0).length, parkedFor: ['Terrain', 'CSG'] },
		scenePath: 'tools/physics/scenarios/%s.luau',
		scenes: prepared.map((s) => s.name),
		cells: out,
	};
}

export function markdown(matrix, board) {
	const s = matrix.summary;
	// (backslashes first, so a cell's own backslash can't cancel the escape of the pipe after it)
	const esc = (x) => String(x).replace(/\\/g, '\\\\').replace(/\|/g, '\\|');
	const md = ['# Physics coverage matrix', '',
		`How many scored NextGen scenes exercise each physics-affecting thing a game can touch, and how many of those are exact. Generated by \`tools/physics/coverage-matrix.mjs\` from ${board} (${s.scenes} scored scenes). Class cells come from r-engine's reflection data.`, '',
		'Levels are graded on targeted scenes (FUZZ composites are counted but not graded): **0** = none, **thin** = 1-2, **covered** = 3+. Detectors read scene text and over-count. Terrain and CSG are parked by the owner.', '',
		`${s.covered} of ${s.graded} cells covered, ${s.withExact} with an exact scene; ${s.zero} at 0, ${s.thin} thin, ${s.parked} parked.`, ''];
	for (const g of GROUPS) {
		md.push(`## ${g}`, '', '| Cell | Level | Scenes | Targeted | Exact | Matched | Examples |', '| --- | --- | ---: | ---: | ---: | ---: | --- |');
		for (const c of matrix.cells.filter((c) => c.group === g)) {
			const names = c.scenes.map((i) => matrix.scenes[i]);
			const examples = names.filter((n) => !n.startsWith('fuzz')).slice(0, 4);
			const away = c.elsewhere ? `${names.length ? '; ' : ''}scored on the ${c.elsewhere.boards.join(', ')} board${c.elsewhere.boards.length > 1 ? 's' : ''}: ${c.elsewhere.scenes.slice(0, 4).join(', ')}` : '';
			md.push(`| ${esc(c.cell)}${c.legacy ? ' (legacy)' : ''} | ${c.level === '0' ? '**0**' : c.level} | ${c.scenes.length} | ${c.targeted} | ${c.exact} | ${c.matched} | ${(examples.length ? examples : names.slice(0, 4)).join(', ')}${away} |`);
		}
		md.push('');
	}
	return md.join('\n');
}

function main(argv) {
	const [boardFile, ...rest] = argv;
	if (!boardFile) throw new Error('usage: coverage-matrix.mjs <scoreboard.json> [--md <out.md>] [--json <out.json>]');
	const opts = {};
	for (let i = 0; i < rest.length; i += 2) opts[rest[i].replace(/^--/, '')] = rest[i + 1];
	const board = JSON.parse(readFileSync(boardFile, 'utf8'));
	// (a scene with no Roblox takes yet is not scored)
	const rows = board.rows.filter((r) => !(r.status === 'error' && r.error === 'missing truth'));
	const matrix = coverageMatrix(readScenes(), [{ board: 'board', rows }, ...profileBoards()], readReflection());
	if (opts.json) writeFileSync(opts.json, `${JSON.stringify(matrix, null, 1)}\n`);
	if (opts.md) writeFileSync(opts.md, markdown(matrix, boardFile.replace(/\\/g, '/').split('/').pop()));
	const s = matrix.summary;
	console.log(`${s.covered} of ${s.graded} cells covered, ${s.withExact} with an exact scene; ${s.zero} at 0, ${s.thin} thin, ${s.parked} parked (${s.scenes} scored scenes)`);
	for (const c of matrix.cells.filter((c) => c.level === '0')) console.log(`  0: ${c.group}: ${c.cell}${c.elsewhere ? ` (scored on ${c.elsewhere.boards.join(', ')})` : ''}`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	try { main(process.argv.slice(2)); } catch (error) { console.error(error.message); process.exit(1); }
}
