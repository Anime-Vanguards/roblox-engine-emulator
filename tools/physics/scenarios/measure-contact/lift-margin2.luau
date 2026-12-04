-- physics: frames=130 context=server tags=contact,margin,probe
-- Held contacts that separate (CONTACT-O, after lift-margin, whose lanes all moved at PH20 and shared one solve batch).
-- Nine 2-stud blocks rest on an anchored floor from birth, each alone in its lane with its own depth (2.0 to 2.8, so
-- its own mass). One lane at a time, 12 frames apart from PH20, a block is moved with zero velocity: "lift" lanes
-- straight up by 0.0002, 0.0005, 0.001, 0.002, 0.005 or 0.01; "tilt" lanes turned about their -X bottom edge so only
-- the +X bottom edge rises by 0.0005, 0.001 or 0.002 (friction/weights-equal's back points). The solver trace's rows
-- per solve of the batch holding that mass show whether a separated held pair keeps its rows before it touches again.
PH.part({ Name = "Floor", Anchored = true, Size = Vector3.new(600, 2, 40), Position = Vector3.new(0, -1, 0) })
local moves = {
	{ "lift", 0.0002 }, { "lift", 0.0005 }, { "lift", 0.001 }, { "lift", 0.002 }, { "lift", 0.005 }, { "lift", 0.01 },
	{ "tilt", 0.0005 }, { "tilt", 0.001 }, { "tilt", 0.002 },
}
for i, move in moves do
	local kind, gap = move[1], move[2]
	local x = (i - 5) * 40
	local name = kind .. "-" .. gap
	local block = PH.part({ Name = name, Size = Vector3.new(2, 2, 2 + (i - 1) * 0.1), Position = Vector3.new(x, 1, 0) })
	block:SetNetworkOwner(nil)
	PH.trace(block, name)
	PH.at(20 + (i - 1) * 12, function()
		if kind == "lift" then
			block.CFrame = CFrame.new(x, 1 + gap, 0)
		else
			block.CFrame = CFrame.new(x - 1, 0, 0) * CFrame.Angles(0, 0, math.asin(gap / 2)) * CFrame.new(1, 1, 0)
		end
		block.AssemblyLinearVelocity, block.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end)
end
PH.run(130)
