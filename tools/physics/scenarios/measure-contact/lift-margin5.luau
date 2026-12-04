-- physics: frames=110 context=server tags=contact,margin,probe
-- When a held contact keeps its rows across a small lift (CONTACT-O, after lift-margin3 and 4: lifts of 5e-7 to 3e-6 kept
-- their rows and 4e-6 and up lost them, except that both lanes moved at PH20, set up 0 and 2e-6, lost them too). Ten
-- 2-stud blocks rest on an anchored floor from birth, each alone in its lane, and are set straight up by their gap with
-- zero velocity at their own frame: 2e-6 at PH20, 24, 28, 36 and 60; exactly 0 at PH44 and 76; 3.5e-6 at PH52; 3e-6 at
-- PH68 and 2.5e-6 at PH84. A lane that keeps its rows stops within its gap; one that loses them falls a 240 Hz tick first.
PH.part({ Name = "Floor", Anchored = true, Size = Vector3.new(600, 2, 40), Position = Vector3.new(0, -1, 0) })
local lanes = {
	{ 20, 2e-6 }, { 24, 2e-6 }, { 28, 2e-6 }, { 36, 2e-6 }, { 44, 0 }, { 52, 3.5e-6 }, { 60, 2e-6 }, { 68, 3e-6 },
	{ 76, 0 }, { 84, 2.5e-6 },
}
for i, lane in lanes do
	local at, gap = lane[1], lane[2]
	local x = (i - 5.5) * 50
	local name = "lift-" .. i .. "-PH" .. at .. "-" .. gap
	local block = PH.part({ Name = name, Size = Vector3.new(2, 2, 2 + (i - 1) * 0.1), Position = Vector3.new(x, 1, 0) })
	block:SetNetworkOwner(nil)
	PH.trace(block, name)
	PH.at(at, function()
		block.CFrame = CFrame.new(x, 1 + gap, 0)
		block.AssemblyLinearVelocity, block.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end)
end
PH.run(110)
