// The vertical impulse is independent of a scene's driven bodies. Keep the
// original endpoint states even when the experiment cannot identify a phase.
export function birthMeasurement(witness) {
	const vector = a => Array.isArray(a) && a.length === 3 && a.every(Number.isFinite);
	const state = s => s && Number.isFinite(s.g) && vector(s.p) && vector(s.v);
	if (witness?.version !== 1 || witness.signal !== "Heartbeat" || !state(witness.born) ||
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
	else if (Math.abs(witness.dt - 1 / 60) > 1e-6) reason = "PH1 duration differs from 1/60 s";
	else if (Math.abs(ph0.v[0] - ph1.v[0]) > 0.00005 || Math.abs(ph0.v[2] - ph1.v[2]) > 0.00005)
		reason = "horizontal velocity changed";
	else if (Math.abs(verticalTicks - ticks) > 0.00005) reason = "gravity impulse differs from an integer fine step";
	else if (ticks < 4 || ticks > 7) reason = "outside the supported 4–7 fine-step range";
	return { witness, verticalTicks, horizontalTicks, ticks: reason ? null : ticks, ...(reason ? { reason } : {}) };
}
