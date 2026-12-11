-- physics: frames=130 context=server tags=contact,margin,probe
-- How far a held contact may open before Studio drops it (CONTACT-O, after lift-margin2: a block lifted 0.0002 off a floor
-- it rested on fell a whole 240 Hz tick, 0.8175/240, before its contact came back, as in r-engine, while a block turned about its
-- bottom edge, that edge left touching, kept the edge's rows on that tick and r-engine did not). Nine 2-stud blocks rest on an
-- anchored floor from birth, each alone in its lane with its own depth (2.0 to 2.8, so its own mass). One lane at a time,
-- 12 frames apart from PH20, a block is set straight up by 0 (its bottom exactly on the floor), 5e-7, 2e-6, 8e-6, 2e-5,
-- 4e-5, 7e-5, 1e-4 or 1.5e-4 with zero velocity. A lane whose rows stay stops within its gap; one that loses them falls a
-- tick first.
PH.part({ Name = "Floor", Anchored = true, Size = Vector3.new(600, 2, 40), Position = Vector3.new(0, -1, 0) })
local gaps = { 0, 5e-7, 2e-6, 8e-6, 2e-5, 4e-5, 7e-5, 1e-4, 1.5e-4 }
for i, gap in gaps do
	local x = (i - 5) * 40
	local name = "lift-" .. i .. "-" .. gap
	local block = PH.part({ Name = name, Size = Vector3.new(2, 2, 2 + (i - 1) * 0.1), Position = Vector3.new(x, 1, 0) })
	block:SetNetworkOwner(nil)
	PH.trace(block, name)
	PH.at(20 + (i - 1) * 12, function()
		block.CFrame = CFrame.new(x, 1 + gap, 0)
		block.AssemblyLinearVelocity, block.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end)
end
PH.run(130)
