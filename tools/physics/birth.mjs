export function isFrameDelta(dt) {
	return Number.isFinite(dt) && dt >= 1 / 60 - 1e-6 && dt <= 1 / 60 + 1e-6;
}

// A role can fire Heartbeat twice after one physics step. At a one-shot wait
// there is no previous Heartbeat timestamp; the extra callback has dt zero.
export const heartbeatWait = `local function waitHeartbeat(previousTime)
	local heartbeat = game:GetService("RunService").Heartbeat
	while true do
		local dt = heartbeat:Wait()
		local now = workspace.DistributedGameTime
		if previousTime == nil then
			if dt ~= 0 then return dt, now end
		elseif now ~= previousTime then
			assert(now > previousTime, "Heartbeat game time moved backwards")
			return dt, now
		end
		previousTime = now
	end
end`;

export function timeResidue(time) {
	if ((typeof time !== "number" && (typeof time !== "string" || !time.trim())) ||
		!(Number(time) >= 0) || !Number.isSafeInteger(Math.round(Number(time) * 240))) return null;
	return Math.round(Number(time) * 240) % 4;
}


// A scene can yield while creating its bodies. When every pre-PH0 callback has
// a creation timestamp, consecutive DGT readings recover the original intervals.
export function setupDeltas(witness, creationTimes = [], frameClock = false) {
	const count = witness.setupPosts;
	if (count === 0) return [];
	if (!Number.isSafeInteger(count) || count < 0) return null;
	const origin = Number(witness.sceneDgt), end = Number(witness.ph0?.distributedGameTime);
	if (!Number.isFinite(origin) || !Number.isFinite(end) || end <= origin) return null;
	const moments = [...new Set([origin, ...creationTimes.map(Number), ...(witness.setupTimes ?? []).map(Number), end])]
		.filter(t => t >= origin && t <= end).sort((a,b) => a-b);
	// On an acknowledged frame clock the game advances by one float32 frame per pump.
	// PH0 may run inside the final PostSimulation, before our listener counts that callback.
	if (frameClock) {
		const dt = Math.fround(1 / 60);
		const frames = Math.round((end - origin) / dt);
		const onGrid = time => time - origin === Math.round((time - origin) / dt) * dt;
		if ((frames === count || frames === count + 1) && moments.every(onGrid)) return Array(frames).fill(dt);
	}
	const finalCallback = witness.setupTimes?.length === count && moments.length === count + 2;
	if (moments.length !== count + 1 && !finalCallback) return null;
	const deltas = moments.slice(1).map((t, i) => Math.fround(t - moments[i]));
	return frameClock && !deltas.every(isFrameDelta) ? null : deltas;
}

// The frames each part-making Async call (CreateMeshPartAsync, SubtractAsync, UnionAsync, IntersectAsync) spent
// before returning, in call order, from one take's creation table (`creationInventory(...).table`). Roblox cooks
// the new part's collision asynchronously: a Box or Hull mesh returns at once, a Default or
// PreciseConvexDecomposition one after one to several frames, a count that varies between takes (Studio 0.749,
// 2026-12-04: 0/0/1/3-4 frames for the four fidelities; SubtractAsync 2-4). r-engine makes the part at once, so its
// replay waits the recorded frames after each call (scenario.mjs setupYieldReplay). Such a part enters the
// workspace with no constructor reading before it (an entry-only row of its class), so its entry time marks its
// call's return. null when the recorded setup frames are not all spent in those calls.
export const yieldingCalls = ["CreateMeshPartAsync", "SubtractAsync", "UnionAsync", "IntersectAsync"];
const yieldedClasses = new Set(["MeshPart", "UnionOperation", "IntersectOperation", "NegateOperation", "PartOperation"]);
export function setupYields(witness, table) {
	if (!witness || !(witness.setupPosts > 0)) return [];
	const posts = (witness.setupTimes ?? []).map(Number);
	if (!table || posts.length !== witness.setupPosts) return null;
	const [strings, times, rows] = table;
	const constructed = new Set(rows.filter(row => row[1] !== 3).map(row => row[0])), entered = new Set();
	const yields = [];
	let spent = 0;
	for (const [id, kind, , time, cls] of rows) {
		if (kind !== 3 || constructed.has(id) || entered.has(id) || !yieldedClasses.has(strings[cls - 1])) continue;
		entered.add(id);
		const at = Number(times[time - 1]);
		const frames = posts.filter(t => t <= at).length;
		if (frames < spent) return null;
		yields.push(frames - spent);
		spent = frames;
	}
	return spent === witness.setupPosts ? yields : null;
}

export function creationInventory(raw, frames) {
	if (!raw) return null;
	const { strings, times, rows } = raw;
	const valid = (index, table) => Number.isSafeInteger(index) && index >= 1 && index <= table.length;
	if (![strings,times,rows].every(Array.isArray) || strings.some(v => typeof v !== "string") ||
		times.some(t => timeResidue(t) === null)) throw new Error("Invalid body creation clock table.");
	const allocated = new Set(), entered = new Set();
	for (const row of rows) {
		if (!Array.isArray(row) || row.length !== 6) throw new Error("Incomplete body creation record.");
		const [id,kind,ph,time,cls,name] = row;
		if (!Number.isSafeInteger(id) || id < 1 || ![1,2,3].includes(kind) || !Number.isSafeInteger(ph) ||
			ph < 0 || ph > frames || !valid(time,times) || !valid(cls,strings) || !valid(name,strings))
			throw new Error("Invalid body creation record.");
		if (kind === 3) entered.add(id);
		else allocated.add(id);
	}
	return { allocations:allocated.size, workspaceEntries:entered.size, entryOnly:[...entered].filter(id=>!allocated.has(id)).length,
		residues:[...new Set(times.map(timeResidue))].sort(), table:[strings,times,rows] };
}

// The vertical impulse is independent of a scene's driven bodies. Keep the
// original endpoint states even when the experiment cannot identify a phase.
export function birthMeasurement(witness, horizontalClock = true) {
	const vector = a => Array.isArray(a) && a.length === 3 && a.every(Number.isFinite);
	const state = s => s && Number.isFinite(s.g) && vector(s.p) && vector(s.v);
	if (![1,2].includes(witness?.version) || witness.signal !== "Heartbeat" || !state(witness.born) ||
		!state(witness.ph0) || !state(witness.ph1) || !Number.isSafeInteger(witness.setupPosts) ||
		witness.setupPosts < 0 || !Number.isFinite(witness.preGravity) || !(witness.dt > 0) || !Number.isFinite(witness.dt))
		throw new Error("Incomplete physics birth witness. Repeat the instrumented capture.");
	const { ph0, ph1 } = witness;
	const verticalTicks = ph0.g > 0 ? 240 * (ph0.v[1] - ph1.v[1]) / ph0.g : null;
	const horizontalTicks = ph0.v[0] === 15 ? (ph1.p[0] - ph0.p[0]) * 16 : null;
	const ticks = Math.round(verticalTicks ?? 0);
	let reason;
	if (witness.setupPosts !== 0) reason = "scenario yielded between creation and PH0";
	else if (!(ph0.g > 0) || ph0.g !== witness.preGravity || ph0.g !== ph1.g) reason = "zero or changing gravity";
	else if (witness.version === 1 && !isFrameDelta(witness.dt)) reason = "PH1 duration differs from 1/60 s";
	else if (Math.abs(ph0.v[0] - ph1.v[0]) > 0.00005 || Math.abs(ph0.v[2] - ph1.v[2]) > 0.00005)
		reason = "horizontal velocity changed";
	else if (Math.abs(verticalTicks - ticks) > 0.00005) reason = "gravity impulse differs from an integer fine step";
	else if (ticks < (witness.version === 1 ? 4 : 0) || ticks > 7) reason = "outside the supported birth range";
	else if (witness.version === 2 && (horizontalTicks === null || Math.abs(horizontalTicks - ticks) > .00005))
		reason = "gravity and translation clocks disagree at birth";
	const { samples, creations, bodyStates, controlReadings, ...endpoints } = witness;
	const phase = timeResidue(witness.sceneDgt);
	const predicted = phase == null ? null : 4 + (4 - phase) % 4;
	const travelTicks = Math.round(horizontalTicks ?? NaN);
	const horizontalBirthTicks = horizontalClock && witness.setupPosts === 0 && ph0.g === 0 && ph1.g === 0 && witness.preGravity === 0 &&
		ph0.v[0] === 15 && ph1.v[0] === 15 && ph0.v[1] === ph1.v[1] && ph0.v[2] === 0 && ph1.v[2] === 0 &&
		travelTicks >= 0 && travelTicks <= 7 && Math.abs(horizontalTicks - travelTicks) <= .00005 ? travelTicks : null;
	return { witness: endpoints, verticalTicks, horizontalTicks, ...(horizontalBirthTicks === null ? {} : {horizontalBirthTicks}), ticks: reason ? null : ticks, ...(reason ? { reason } : {}),
		...(phase == null ? {} : { worldPhase:phase, nominalBirthTicks:predicted,
			nominalPredictionConfirmed: reason || !isFrameDelta(witness.dt) ? null : ticks===predicted }) };
}

const ulp32 = value => value ? 2 ** (Math.floor(Math.log2(Math.abs(value))) - 23) : 2 ** -149;

// Semi-implicit gravity gives dy = v0*T - g*(T*T + sum(h*h))/2. Different
// permutations of the same strides have the same endpoints in exact arithmetic.
export function classifyIntegrations(ticks, y0, y1, v0, v1, gravity) {
	if (ticks === 0) return { sumSquared:0, steps:{fine:0, half:0, coarse:0, count:0} };
	const seconds = ticks/240;
	const sumSquared = (v0*seconds - (y1-y0))*2*240*240/gravity - ticks*ticks;
	const possible = [];
	if (ticks <= 64) for (let coarse=0; 4*coarse <= ticks; coarse++) {
		for (let half=0; 2*half+4*coarse <= ticks; half++) {
			const fine=ticks-2*half-4*coarse, count=fine+half+coarse;
			const errorY=(count+2)*.5*Math.max(ulp32(y0),ulp32(y1)) +
				seconds*(count+1)*Math.max(ulp32(v0),ulp32(v1));
			if (Math.abs(sumSquared-(fine+4*half+16*coarse)) <= Math.max(.001,errorY*2*240*240/gravity))
				possible.push({fine,half,coarse,count});
		}
	}
	return { sumSquared, steps:possible.length===1 ? possible[0] : null };
}

// Under the Next Generation solver the first step after a rate increase still
// applies gravity over the previous, longer step, so the velocity loses p - q
// ticks of gravity more than the n ticks of time the translation measures (p and
// q the old and new strides in 1/240 s). Measured on the 6,634 raw Studio 0.749
// nextgen takes in the truth cache (2026-12-04): each of the 6,442 frames where
// the two clocks disagreed had an excess of 2 at a 1/60 -> 1/120 change (PH12 at
// gravity 196.2) or 1 at 1/120 -> 1/240 (PH43). r-engine's witness does the same. The
// translation needs no stride model, so it gives the elapsed time. The previous
// PH must have a measured step count. When its stride is unresolved (a far-away
// witness's float32 height), the excess alone must fit one such change.
// The rule is the NextGen solver's; scenario.mjs's useSolver sets it.
let nextgenRateRule = false;
export function useRateIncreaseRule(on) { nextgenRateRule = on; }
const strideTicks = s => !s?.count ? null : s.fine === s.count ? 1 : s.half === s.count ? 2 : s.coarse === s.count ? 4 : null;
function rateIncrease(n, vertical, tolerance, previousStride) {
	const m = Math.round(vertical);
	if (!(n > 0) || Math.abs(vertical - m) > tolerance) return null;
	const p = strideTicks(previousStride);
	for (const q of [1, 2]) {
		if (n % q || !(p ? [p] : [2, 4]).some(old => old > q && m - n === old - q)) continue;
		return { fine: q === 1 ? n : 0, half: q === 2 ? n / 2 : 0, coarse: 0, count: n / q };
	}
	return null;
}

export function stepMeasurement(witness, frames, callbackDt, horizontalClock = true) {
	if (witness?.version !== 2 || typeof witness.samples !== "string") throw new Error("Missing per-PH physical clock.");
	const samples = witness.samples.split(" ");
	if (samples.length !== frames || (callbackDt && callbackDt.length !== frames)) throw new Error("Incomplete per-PH physical clock.");
	const ticks = [], held = [], unknown = [], reasons = {}, integrations = [], sumSquared = [], dtSeries = [], horizontalOnly = [], frameReasons = [], rateIncreases = [];
	let previous = witness.ph0;
	for (const [i, sample] of samples.entries()) {
		const fields = sample.split(",");
		const values = fields.map(Number);
		if (values.length !== (witness.sampleFormat === 2 ? 11 : 9) || fields.some(v => !v.length) || !values.every(Number.isFinite))
			throw new Error("Invalid physical witness at PH" + (i + 1));
		let [x,y,z,vx,vy,vz,preGravity,g,dt,gameTime,present] = values;
		if (witness.sampleFormat === 2 && (timeResidue(gameTime) === null || (present !== 0 && present !== 1)))
			throw new Error("Invalid game clock or witness presence at PH" + (i + 1));
		// Native vectors are float32. Nine significant digits in older samples
		// round-trip to that original word, including negative zero.
		[x,y,z,vx,vy,vz,preGravity,g]=[x,y,z,vx,vy,vz,preGravity,g].map(Math.fround);
		const ph=i+1;
		if (!(dt > 0) || (callbackDt && Math.abs(dt - callbackDt[i]) > 1e-7)) throw new Error("Physical witness and callback identify different PH intervals.");
		dtSeries.push(dt);
		let count = null, reason, lag = null;
		const horizontal = (x - previous.p[0]) * 16;
		const n = Math.round(horizontal);
		const xTolerance = Math.max(.00005, 32 * Math.max(ulp32(x),ulp32(previous.p[0])));
		if (present === 0 || (horizontalClock && g === 0 && previous.present === 0)) reason = "witness left Workspace";
		else if (Math.abs(previous.v[0] - 15) > .00005 || Math.abs(vx - 15) > .00005 ||
			Math.abs(previous.v[2]) > .00005 || Math.abs(vz) > .00005) reason = "horizontal velocity changed";
		else if (n < 0 || !Number.isSafeInteger(n) || xTolerance >= .25 || Math.abs(horizontal - n) > xTolerance) reason = "unresolved translation";
		else if (horizontalClock && (present === 1 || n > 0) && previous.present !== 0 &&
			Math.min(previous.g,preGravity,g) >= 0 && (g === 0 || preGravity !== g || Math.fround(previous.g) !== g)) {
			// Gravity is vertical. At a gravity edit its old and new values bound the
			// possible impulse; horizontal travel still measures elapsed time independently.
			const seconds = n/240;
			const largestGravity = Math.max(previous.g,preGravity,g);
			const impulse = previous.v[1] - vy;
			const velocityTolerance = (n+2)*Math.max(ulp32(vy),ulp32(previous.v[1]));
			const velocityAgrees = largestGravity === 0 ? vy === previous.v[1] :
				impulse >= -velocityTolerance && impulse <= largestGravity*seconds+velocityTolerance;
			const yTolerance = (n + 2) * Math.max(ulp32(y), ulp32(previous.p[1]));
			const travel = y-previous.p[1];
			if (vx !== 15 || previous.v[0] !== 15 || vz !== 0 || previous.v[2] !== 0 || z !== previous.p[2] || !velocityAgrees ||
				travel < Math.min(vy,previous.v[1])*seconds-yTolerance || travel > Math.max(vy,previous.v[1])*seconds+yTolerance ||
				(n === 0 && (y !== previous.p[1] || vy !== previous.v[1])))
				reason = "horizontal witness disagrees with free motion";
			else { count = n; horizontalOnly.push(ph); }
		} else if (!(g > 0) || preGravity !== g || Math.fround(previous.g) !== g) reason = "zero or changing gravity";
		else {
			const vertical = (previous.v[1] - vy) * 240 / g;
			// A sequence of rounded float32 velocity updates accumulates up to
			// half an ULP per addition. The translating witness supplies n independently.
			const vTolerance = Math.max(.00005, (n + 2) * Math.max(ulp32(previous.v[1]),ulp32(vy)) * 120 / g);
			if (vTolerance < .25 && Math.abs(vertical - n) > vTolerance && ticks.at(-1) != null && nextgenRateRule) lag = rateIncrease(n, vertical, vTolerance, integrations.at(-1));
			if (lag) { count = n; rateIncreases.push(ph); }
			else if (vTolerance >= .25 || Math.abs(vertical - n) > vTolerance) reason = "gravity and translation clocks disagree";
			else if (n === 0 && (x !== previous.p[0] || y !== previous.p[1] || z !== previous.p[2] ||
				vx !== previous.v[0] || vy !== previous.v[1] || vz !== previous.v[2])) reason = "position or velocity changed during a possible hold";
			else count = n;
		}
		frameReasons.push(reason ?? null);
		ticks.push(count);
		const stride = lag ? { steps:lag, sumSquared:null } :
			count === null || (horizontalOnly.at(-1) === ph && count !== 0) ? null : classifyIntegrations(count,previous.p[1],y,previous.v[1],vy,g);
		integrations.push(stride?.steps ?? null);
		sumSquared.push(stride?.sumSquared ?? null);
		if (count === null) { unknown.push(ph); reasons[reason] = (reasons[reason] ?? 0) + 1; }
		else if (count === 0) held.push(ph);
		previous = {p:[x,y,z],v:[vx,vy,vz],g,present};
	}
	return { ticks, held, unknown, reasons, integrations, sumSquared, horizontalOnly, frameReasons, rateIncreases, dt:dtSeries };
}

// Under a --fluid-forces profile the birth witness's own bodies (the falling __PhysicsBirthWitness and the thrown
// __PhysicsIndependentClock) are built drag-free: their gravity fit and the independent clock fail under drag. Both the
// Studio capture and r-engine's own scoring run take it (r-engine has fluid forces since AERO-O). The source keeps the checkout's
// line endings (CRLF under core.autocrlf), so the line anchor takes either.
export function dragFreeObserve(source) {
	const swaps = [[/\tpart\.CastShadow = false(\r?\n)/g, "$&\tpart.EnableFluidForces = false$1"],
		[/CastShadow=false \},workspace\)/g, "CastShadow=false, EnableFluidForces=false },workspace)"]];
	for (const [from, to] of swaps) {
		if ((source.match(from) ?? []).length !== 1) throw new Error("birth-witness.luau changed: no single " + from);
		source = source.replace(from, to);
	}
	return source;
}
