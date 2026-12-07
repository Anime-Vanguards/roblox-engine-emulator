-- physics: frames=90 context=server tags=sleep,wake,cframe,edit,moved-load,margin,probe
-- How far a sleeping box may be lifted and still take its first step on its old contact (CORE-O, after moved-load-asleep
-- and lift-margin3 to 5). 2-stud boxes rest each on its own anchored 4x2x4 pad (asleep by f75, as in moved-load-asleep),
-- and one CFrame write at f75 sets each straight up by its gap: 2e-6, 5e-6, 1e-5, 3e-5, 1e-4, 1e-3, 0.01 or 0.05. A lane
-- that keeps its old contact sinks only the resting 5.5e-5 on the write frame; one that loses it falls a 240 Hz tick
-- (0.8175/240 = 0.0034) first. Awake1e-5 is the same lift at f10, while the box is still awake (lift-margin3: falls a tick).
local V = Vector3.new

local lanes = {
	{ name = "Lift2e-6", frame = 75, gap = 2e-6 },
	{ name = "Lift5e-6", frame = 75, gap = 5e-6 },
	{ name = "Lift1e-5", frame = 75, gap = 1e-5 },
	{ name = "Lift3e-5", frame = 75, gap = 3e-5 },
	{ name = "Lift1e-4", frame = 75, gap = 1e-4 },
	{ name = "Lift1e-3", frame = 75, gap = 1e-3 },
	{ name = "Lift0.01", frame = 75, gap = 0.01 },
	{ name = "Lift0.05", frame = 75, gap = 0.05 },
	{ name = "Awake1e-5", frame = 10, gap = 1e-5 },
}
for i, lane in lanes do
	local x = 12 * (i - 1)
	PH.part({ Name = lane.name .. "Pad", Size = V(4, 2, 4), Position = V(x, -1, 0), Anchored = true })
	local box = PH.part({ Name = lane.name, Size = V(2, 2, 2), Position = V(x, 1, 0) })
	PH.trace(box)
	PH.at(lane.frame, function()
		box.CFrame = CFrame.new(x, 1 + lane.gap, 0)
	end)
end
PH.at(74, function()
	PH.note("awake", workspace:GetNumAwakeParts())
end)

PH.run()
