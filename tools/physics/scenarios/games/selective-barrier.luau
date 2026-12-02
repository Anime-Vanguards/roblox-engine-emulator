-- physics: frames=110 context=server tags=conveyor,pair-filter,contact studio-version=0.747
-- A belt drives two crates into one barrier. A NoCollisionConstraint lets one crate reach the goal while the barrier holds its neighbour.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local function part(name, size, position, anchored)
	return PH.part({ Name = name, Size = size, Position = position, Anchored = anchored })
end

local deck = part("Belt", V(28, 1, 10), V(0, -0.5, 0), true)
local barrier = part("Barrier", V(0.7, 4, 10), V(0, 2, 0), true)
local goal = part("Goal", V(0.4, 3, 10), V(6, 1.5, 0), true)
goal.CanCollide = false
part("Runout", V(20, 1, 10), V(24, -0.5, 0), true)
local filtered = part("FilteredCrate", V(1.6, 1.6, 1.6), V(-6, 0.82, -2.5), false)
local blocked = part("BlockedCrate", V(1.6, 1.6, 1.6), V(-6, 0.82, 2.5), false)

local filter = Instance.new("NoCollisionConstraint")
filter.Part0, filter.Part1 = filtered, barrier
filter.Parent = filtered
local reached, hit = false, false
PH.watch(goal.Touched, "goal", function(other)
	if other == filtered then reached = true end
	return other.Name
end)
PH.watch(barrier.Touched, "barrier", function(other)
	if other == blocked then hit = true end
	return other.Name
end)
PH.at(6, function() deck.AssemblyLinearVelocity = V(12, 0, 0) end)
PH.trace(filtered, "filtered")
PH.trace(blocked, "blocked")
PH.at(110, function()
	PH.note("filtered-goal", if reached then 1 else 0)
	PH.note("blocked-contact", if hit then 1 else 0)
	PH.note("blocked-x", blocked.Position.X)
	PH.note("filtered-x", filtered.Position.X)
end)
PH.run(110)
