-- physics: frames=220 context=server tags=sleep,weld,conveyor,support chaotic studio-version=0.747
-- Two welded pallets settle on separate shelves. Moving one shelf drops its pallet onto a belt while the other pallet stays parked.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local function part(name, size, position, anchored)
	return PH.part({ Name = name, Size = size, Position = position, Anchored = anchored })
end

local function pallet(name, z)
	local bed = part(name, V(4, 0.8, 2.4), V(-9, 7.42, z), false)
	local load = part(name .. "Load", V(2, 1.5, 1.8), bed.Position + V(0, 1.15, 0), false)
	local link = Instance.new("WeldConstraint")
	link.Part0, link.Part1 = bed, load
	link.Parent = bed
	return bed, load
end

local shelf = part("RetractingShelf", V(10, 1, 5), V(-9, 6.5, -4), true)
part("FixedShelf", V(10, 1, 5), V(-9, 6.5, 4), true)
local belt = part("Belt", V(68, 1, 16), V(7, -0.5, 0), true)
belt.AssemblyLinearVelocity = V(10, 0, 0)
local moving, load = pallet("MovingPallet", -4)
local parked = pallet("ParkedPallet", 4)
local offset = moving.CFrame:ToObjectSpace(load.CFrame)
local startX, startParked = moving.Position.X, parked.Position
local restSpeed, touched = 0, false

PH.watch(belt.Touched, "lower-contact", function(other)
	if other == moving then touched = true end
	return other.Name
end)
PH.at(95, function()
	restSpeed = math.max(moving.AssemblyLinearVelocity.Magnitude, parked.AssemblyLinearVelocity.Magnitude)
	startX, startParked = moving.Position.X, parked.Position
	shelf.CFrame += V(0, 0, -30)
end)
PH.trace(moving, "released-pallet")
PH.trace(load, "welded-load")
PH.trace(parked, "parked-pallet")
PH.at(220, function()
	PH.note("rest-speed", restSpeed)
	PH.note("belt-contact", if touched then 1 else 0)
	PH.note("carried-distance", moving.Position.X - startX)
	PH.note("parked-distance", (parked.Position - startParked).Magnitude)
	PH.note("weld-gap", ((moving.CFrame * offset).Position - load.Position).Magnitude)
end)
PH.run(220)
