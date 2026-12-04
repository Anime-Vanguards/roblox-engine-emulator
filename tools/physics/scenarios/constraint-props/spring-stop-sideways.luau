-- physics: frames=40 context=server tags=spring,limits,constraint-props,spring-stop
-- Variant of spring-length-limits for the lower length stop: as spring-length-limits with the weight given 12 studs/s sideways at the start. Stiffness 20, Damping 0.5, MaxLength 5; CurrentLength is noted at f1-f6.
local V = Vector3.new

local hook = PH.part({ Name = "Hook", Size = V(1, 1, 1), Position = V(0, 20, 0), Anchored = true, CanCollide = false })
local weight = PH.part({ Name = "Weight", Size = V(2, 2, 2), Position = V(0, 17, 0), CanCollide = false })
local a0 = Instance.new("Attachment", hook)
local a1 = Instance.new("Attachment", weight)
a1.Position = V(0, 1, 0)
local spring = Instance.new("SpringConstraint")
spring.Attachment0, spring.Attachment1 = a0, a1
spring.FreeLength = 2
spring.Stiffness = 20
spring.Damping = 0.5
spring.LimitsEnabled = true
spring.MinLength = 2
spring.MaxLength = 5
spring.Parent = hook
PH.trace(weight)
weight.AssemblyLinearVelocity = V(12, 0, 0)
for f = 1, 6 do
	PH.at(f, function()
		local ok, length = pcall(function() return spring.CurrentLength end)
		PH.note("length", if ok then string.format("%.9g", length) else "unavailable")
	end)
end

PH.run()
