-- parity: capture=hand
-- A ParticleEmitter's Detail & Warp members, which Studio 0.749's beta "Particle Emitter Detail & Warp Effects" adds and its API
-- dump does not carry: what a new emitter reads, a write of each type read back, a wrong type's refusal, a clone, and a reset.
-- Captured by hand, twice, in a Studio play test with the beta on, the body as run.mjs wraps it (the prelude, `print` a collector) in
-- a LocalScript in StarterPlayerScripts: a live client has no beta, so `--capture` leaves it out (README.md, capture=hand). No
-- server capture.
local function Text(Value)
	local Kind = typeof(Value)
	if Kind == "NumberSequence" then
		local Points = {}
		for _, Point in Value.Keypoints do
			table.insert(Points, P.f32s(Point.Time, Point.Value, Point.Envelope))
		end
		return table.concat(Points, ", ")
	elseif Kind == "NumberRange" then
		return P.f32s(Value.Min, Value.Max)
	elseif Kind == "Content" then
		return tostring(Value.SourceType) .. " " .. tostring(Value.Uri)
	end
	return Kind .. " " .. tostring(Value)
end
local Names = {
	"DetailEnabled", "DetailContent", "DetailSize", "DetailSquash", "DetailRotation", "DetailRotSpeed", "DetailScrollSpeedX",
	"DetailScrollSpeedY", "DetailWarpStrength", "BaseWarpStrength", "WarpEnabled", "WarpContent", "WarpSize", "WarpSquash",
	"WarpRotation", "WarpRotSpeed", "WarpScrollSpeedX", "WarpScrollSpeedY", "AlphaErosion",
}
local Emitter = Instance.new("ParticleEmitter") :: any
for _, Name in Names do
	print("new", Name, P.try(function()
		return Text(Emitter[Name])
	end))
end
local Writes = table.clone({
	{ "DetailEnabled", true },
	{ "WarpContent", Content.fromUri("rbxassetid://7") },
	{ "AlphaErosion", NumberSequence.new(0.5) },
	{ "WarpSize", NumberSequence.new({ NumberSequenceKeypoint.new(0, 2, 0.5), NumberSequenceKeypoint.new(1, 0.25) }) },
	{ "DetailRotation", NumberRange.new(-30, 45) },
	{ "DetailEnabled", 0 },
	{ "WarpContent", "rbxassetid://8" },
	{ "AlphaErosion", 0.5 },
	{ "DetailRotation", 5 },
})
for _, Write in Writes do
	local Name, Value = Write[1], Write[2]
	print("write", Name, typeof(Value), P.try(function()
		Emitter[Name] = Value
		return Text(Emitter[Name]), Emitter:IsPropertyModified(Name)
	end))
end
local Copy = Emitter:Clone()
for _, Name in { "DetailEnabled", "WarpContent", "AlphaErosion", "WarpSize", "DetailRotation" } do
	print("clone", Name, Text(Copy[Name]))
end
for _, Name in { "WarpContent", "AlphaErosion" } do
	print("reset", Name, P.try(function()
		Emitter:ResetPropertyToDefault(Name)
		return Text(Emitter[Name]), Emitter:IsPropertyModified(Name)
	end))
end
