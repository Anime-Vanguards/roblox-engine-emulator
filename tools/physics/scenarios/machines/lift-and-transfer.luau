-- physics: frames=270 context=server tags=prismatic,servo,conveyor chaotic studio-version=0.747
-- A servo raises a loaded platform. A horizontal impulse unloads the crate onto a shelf.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end

local function joint(kind, first, second, firstFrame, secondFrame)
	local constraint = Instance.new(kind)
	constraint.Attachment0 = attachment(first, firstFrame)
	constraint.Attachment1 = attachment(second, secondFrame or firstFrame)
	constraint.Parent = first
	return constraint
end

local alongY = CFrame.Angles(0, 0, math.pi / 2)

local rail = block("Rail", V(0.2, 0.2, 0.2), CF(0, 2, 0), true)
rail.CanCollide = false
local deck = block("Deck", V(6, 0.8, 6), rail.CFrame)
local lift = joint("PrismaticConstraint", rail, deck, rail.CFrame * alongY)
lift.ActuatorType, lift.Speed, lift.ServoMaxForce = Enum.ActuatorType.Servo, 9, 1000000
local cargo = block("Crate", V(2, 2, 2), CF(0, 3.42, 0))
local shelf = block("Shelf", V(14, 0.8, 7), CF(10, 10, 0), true)
PH.at(20, function() lift.TargetPosition = 8 end)
PH.at(125, function() cargo:ApplyImpulse(V(30, 0, 0) * cargo.AssemblyMass) end)
local delivered = false
PH.watch(shelf.Touched, "shelf", function(p) if p == cargo then delivered = true end return p.Name end)
PH.trace(deck, "deck")
PH.trace(cargo, "crate")

PH.at(270, function()
	PH.note("delivered", if delivered then 1 else 0)
	PH.note("lift-travel", deck.Position.Y - 2)
end)
PH.run(270)
