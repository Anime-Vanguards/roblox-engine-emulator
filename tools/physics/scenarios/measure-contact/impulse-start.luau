-- physics: frames=62 context=server tags=contact,impulse,angular-impulse studio-version=0.747
-- Blocks resting on a floor take ApplyImpulse / ApplyAngularImpulse while in contact: the velocity stage's start and
-- inertial target on the tick that consumes the impulse (solver trace inertial_term_before), against the shockwave
-- debris finding that the start is the pre-impulse velocity. Bodies of one rate share a solve, so every event has its
-- own frame and the resting lanes add only their known ½·m·|g·dt|².
-- rest-push-*: one impulse on a resting block (sideways at 8, straight into the floor at 10). spin-twist-*: a spin write
-- and an angular impulse on the same frame (12 and 30, past the first write's 240 Hz hold): the order of the impulse
-- against spin damping. crate-*: an impulse every frame, at the resting 60 Hz rate (34-44) and after a velocity write
-- holds the island at 240 Hz (write 48, impulses 49-58).
PH.part({ Name = "Floor", Anchored = true, Size = Vector3.new(400, 2, 60), Position = Vector3.new(0, -1, 0),
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
local lanes = {
	{ name = "rest-push-x", density = 1 },
	{ name = "rest-push-down", density = 1.25 },
	{ name = "spin-twist-same", density = 1.5 },
	{ name = "spin-twist-against", density = 1.75 },
	{ name = "crate-60", density = 2 },
	{ name = "crate-240", density = 2.25 },
}
local blocks = {}
for lane, input in lanes do
	local block = PH.part({ Name = input.name, Size = Vector3.new(2, 1, 2), Position = Vector3.new((lane - 3.5) * 40, 0.5, 0),
		CustomPhysicalProperties = PhysicalProperties.new(input.density, 0.3, 0, 1, 1) })
	block:SetNetworkOwner(nil)
	PH.trace(block, input.name)
	blocks[input.name] = block
end
PH.at(8, function()
	local b = blocks["rest-push-x"]
	b:ApplyImpulse(b.AssemblyMass * Vector3.new(6, 0, 0))
end)
PH.at(10, function()
	local b = blocks["rest-push-down"]
	b:ApplyImpulse(b.AssemblyMass * Vector3.new(0, -6, 0))
end)
PH.at(12, function()
	local b = blocks["spin-twist-same"]
	b.AssemblyAngularVelocity = Vector3.new(0, 3, 0)
	b:ApplyAngularImpulse(b.AssemblyMass * Vector3.new(0, 2, 0))
end)
PH.at(30, function()
	local b = blocks["spin-twist-against"]
	b.AssemblyAngularVelocity = Vector3.new(0, -4, 0)
	b:ApplyAngularImpulse(b.AssemblyMass * Vector3.new(0, 6, 0))
end)
for frame = 34, 44 do
	PH.at(frame, function()
		local b = blocks["crate-60"]
		b:ApplyImpulse(b.AssemblyMass * Vector3.new(1.5, 0, 0))
	end)
end
PH.at(48, function()
	blocks["crate-240"].AssemblyLinearVelocity = Vector3.new(0.5, 0, 0)
end)
for frame = 49, 58 do
	PH.at(frame, function()
		local b = blocks["crate-240"]
		b:ApplyImpulse(b.AssemblyMass * Vector3.new(1.5, 0, 0))
	end)
end
PH.run()
