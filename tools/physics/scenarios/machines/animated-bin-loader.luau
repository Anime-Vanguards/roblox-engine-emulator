-- physics: frames=180 context=server tags=animation-constraint,weld,conveyor,release studio-version=0.747
-- A kinematic animation joint carries a welded parcel to a belt. Disabling the joint drops the parcel, and the belt feeds it into the receiving tray.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local function part(name, size, pos, anchored)
	return PH.part({ Name = name, Size = size, Position = pos, Anchored = anchored })
end

local base = part("Rail", V(0.35, 0.35, 0.35), V(-7, 8, 0), true)
base.CanCollide = false
local parcel = part("Parcel", V(2, 1.3, 1.8), base.Position, false)
local offset = CFrame.new(0, 0.9, 0)
local cap = part("Cap", V(1.3, 0.5, 1), (parcel.CFrame * offset).Position, false)
cap.CanCollide = false
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = parcel, cap, parcel

local carrier = Instance.new("AnimationConstraint")
carrier.Attachment0 = Instance.new("Attachment", base)
carrier.Attachment1 = Instance.new("Attachment", parcel)
carrier.IsKinematic = true
carrier.MaxForce, carrier.MaxTorque = 0, 0
carrier.Parent = parcel

local belt = part("Belt", V(5, 1, 16), V(7, 0, 0), true)
belt.AssemblyLinearVelocity = V(0, 0, 15)
local tray = part("Tray", V(7, 0.8, 9), V(7, -1.7, 12.5), true)
part("Backstop", V(7, 4, 0.5), V(7, 0, 17), true)
local carried, touched, received = false, false, false
PH.watch(belt.Touched, "belt", function(other)
	if other == parcel then touched = true end
	return other.Name
end)
PH.watch(tray.Touched, "tray", function(other)
	if other == parcel then received = true end
	return other.Name
end)
PH.trace(parcel, "parcel")
PH.trace(cap, "cap")

for frame = 10, 34 do
	PH.at(frame, function()
		carrier.Transform = CFrame.new(14 * (frame - 10) / 24, 0, 0)
	end)
end
PH.at(49, function()
	carried = math.abs(parcel.Position.X - belt.Position.X) < 0.15 and parcel.Position.Y > 7.5
	carrier.Enabled = false
end)
PH.at(180, function()
	PH.note("carried-to-belt", if carried then 1 else 0)
	PH.note("belt-contact", if touched then 1 else 0)
	PH.note("received", if received then 1 else 0)
	PH.note("weld-gap", (cap.Position - (parcel.CFrame * offset).Position).Magnitude)
end)
PH.run(180)
