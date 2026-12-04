-- physics: frames=100 context=server tags=sleep,wake,cframe,edit,moved-load
-- Moved-load rule, asleep versus awake (CORE-O follow-up to moved-load): 2-stud boxes rest each on its own anchored 4x2x4 pad, and one CFrame write moves each. Raise05 and Raise5: sleeping boxes raised 0.5 and 5 studs at PH75. OffEdge: a sleeping box moved 5 studs sideways at PH75, at the same height, past its pad's edge onto nothing. AwakeRaise05: a box raised 0.5 stud at PH10, before it can have slept. Each moved box's position is noted right after the write and at the next PostSimulation.
local V = Vector3.new
local run = game:GetService("RunService")

local lanes = {
	{ name = "Raise05", frame = 75, move = V(0, 0.5, 0) },
	{ name = "Raise5", frame = 75, move = V(0, 5, 0) },
	{ name = "OffEdge", frame = 75, move = V(0, 0, 5) },
	{ name = "AwakeRaise05", frame = 10, move = V(0, 0.5, 0) },
}
local function note(label, box)
	local p = box.Position
	PH.note(label .. " " .. box.Name, string.format("%.9g %.9g %.9g", p.X, p.Y, p.Z))
end
for i, lane in lanes do
	local x = 12 * (i - 1)
	PH.part({ Name = lane.name .. "Pad", Size = V(4, 2, 4), Position = V(x, -1, 0), Anchored = true })
	local box = PH.part({ Name = lane.name, Size = V(2, 2, 2), Position = V(x, 1, 0) })
	PH.trace(box)
	PH.at(lane.frame, function()
		box.CFrame = box.CFrame + lane.move
		note("written", box)
		run.PostSimulation:Once(function() note("postsim", box) end)
	end)
end

PH.run()
