-- physics: frames=150 context=server tags=contact,margin,probe
-- The gap a NextGen contact spans (CONTACT-O, after lift-margin3: a block set straight up off a floor it rested on kept
-- its rows at 5e-7 and 2e-6, lost them at 8e-6 and up, and lost them too when set exactly on the floor). Eleven 2-stud
-- blocks, each alone in its lane. "lift" lanes rest on an anchored floor from birth and are set up by their gap with zero
-- velocity, one lane at a time, 12 frames apart from PH20; two lanes repeat 2e-6 at the floor's far ends to see whether
-- the margin follows the position. "spawn" lanes create a new block at its gap above the floor at the same times. A lane
-- that keeps or gets rows stops within its gap; one without them falls a 240 Hz tick (0.8175/240) first.
PH.part({ Name = "Floor", Anchored = true, Size = Vector3.new(600, 2, 40), Position = Vector3.new(0, -1, 0) })
local lanes = {
	{ "lift", 2e-6 }, { "lift", 3e-6 }, { "spawn", 5e-7 }, { "lift", 4e-6 }, { "spawn", 2e-6 }, { "lift", 5e-6 },
	{ "spawn", 5e-6 }, { "lift", 6e-6 }, { "spawn", 1e-5 }, { "lift", 7e-6 }, { "lift", 2e-6 },
}
for i, lane in lanes do
	local kind, gap = lane[1], lane[2]
	local x = (i - 6) * 45
	local name = kind .. "-" .. i .. "-" .. gap
	local size = Vector3.new(2, 2, 2 + (i - 1) * 0.1)
	local at = 20 + (i - 1) * 12
	if kind == "lift" then
		local block = PH.part({ Name = name, Size = size, Position = Vector3.new(x, 1, 0) })
		block:SetNetworkOwner(nil)
		PH.trace(block, name)
		PH.at(at, function()
			block.CFrame = CFrame.new(x, 1 + gap, 0)
			block.AssemblyLinearVelocity, block.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		end)
	else
		PH.at(at, function()
			local block = PH.part({ Name = name, Size = size, Position = Vector3.new(x, 1 + gap, 0) })
			block:SetNetworkOwner(nil)
			PH.trace(block, name)
		end)
	end
end
PH.run(150)
