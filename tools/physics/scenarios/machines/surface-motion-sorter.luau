-- physics: frames=180 context=server tags=conveyor,kinematic,friction,catch chaotic studio-version=0.747
-- Two parallel decks sort identical crates into different bins using surface velocity on one deck and scripted translation on the other.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local belt = block("Belt", V(16, 0.6, 5), CF(-3, 5, -4), true)
local shuttle = block("Shuttle", V(16, 0.6, 5), CF(-3, 5, 4), true)
local beltCrate = block("BeltCrate", V(1.6, 1.6, 1.6), CF(-8, 6.12, -4))
local shuttleCrate = block("ShuttleCrate", V(1.6, 1.6, 1.6), CF(-8, 6.12, 4))
local forward = block("ForwardBin", V(23, 1, 6), CF(14, -0.5, -4), true)
local below = block("LowerBin", V(14, 1, 6), CF(-8, -0.5, 4), true)
local delivered, dropped = false, false
PH.watch(forward.Touched, "forward-bin", function(p) if p == beltCrate then delivered = true end return p.Name end)
PH.watch(below.Touched, "lower-bin", function(p) if p == shuttleCrate then dropped = true end return p.Name end)
PH.at(15, function() belt.AssemblyLinearVelocity = V(14, 0, 0) end)
for f = 15, 105 do PH.at(f, function() shuttle.CFrame += V(14 / 60, 0, 0) end) end
PH.trace(beltCrate, "belt-crate")
PH.trace(shuttleCrate, "shuttle-crate")
PH.trace(shuttle, "shuttle")

PH.at(180, function()
	PH.note("forward-bin", if delivered then 1 else 0)
	PH.note("lower-bin", if dropped then 1 else 0)
	PH.note("separation", beltCrate.Position.X - shuttleCrate.Position.X)
end)
PH.run(180)
