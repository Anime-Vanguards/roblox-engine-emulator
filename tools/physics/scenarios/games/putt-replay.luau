-- physics: frames=185 context=client tags=replay,impulse,rolling,contact studio-version=0.747
-- A local putting preview and a second ball play the same stroke from the same tee. Both fall into the cup.

local V = Vector3.new
local function rail(name, size, position)
	return PH.part({ Name = name, Size = size, Position = position, Anchored = true })
end

rail("Green", V(18, 1, 5), V(-5, -0.5, 0))
rail("LeftRail", V(25, 4, 0.4), V(-1.5, 0, -2.7))
rail("RightRail", V(25, 4, 0.4), V(-1.5, 0, 2.7))
rail("EndWall", V(0.5, 5, 5.4), V(10.75, -0.5, 0))
local cup = rail("Cup", V(6.5, 0.6, 5), V(7.25, -2.3, 0))

local active
local started = 0
local arrivals = {}
PH.watch(cup.Touched, "cup", function(other)
	if other == active and not arrivals[other.Name] then
		arrivals[other.Name] = PH.frame() - started
	end
	return other.Name
end)

local function putt(label)
	if active then active:Destroy() end
	active = PH.part({
		Name = label,
		Shape = Enum.PartType.Ball,
		Size = V(1.3, 1.3, 1.3),
		Position = V(-7, 0.68, 0),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1),
	})
	PH.trace(active, label)
	started = PH.frame()
	active:ApplyImpulse(V(22, 0, 0) * active.AssemblyMass)
end

PH.at(8, function() putt("Preview") end)
PH.at(98, function() putt("Replay") end)
PH.at(185, function()
	PH.note("preview-scored", if arrivals.Preview then 1 else 0)
	PH.note("replay-scored", if arrivals.Replay then 1 else 0)
	local delta = if arrivals.Preview and arrivals.Replay then math.abs(arrivals.Preview - arrivals.Replay) else -1
	PH.note("arrival-difference", delta)
end)
PH.run(185)
