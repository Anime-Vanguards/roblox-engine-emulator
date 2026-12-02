-- physics: frames=8 context=server tags=explosion studio-version=0.747
workspace.Gravity = 0
local phase = "setup"
local run = game:GetService("RunService")
local post = run.PostSimulation:Connect(function() phase = "post" end)
local heart = run.Heartbeat:Connect(function() phase = "heartbeat" end)
local cases = {
	{ "Zero", 0, 6, Enum.ExplosionType.Craters },
	{ "Low", 1024, 6, Enum.ExplosionType.NoCraters },
	{ "Double", 2048, 6, Enum.ExplosionType.Craters },
	{ "Default", 500000, 6, Enum.ExplosionType.NoCraters },
	{ "Point", 1024, 0, Enum.ExplosionType.NoCraters },
}
for index, case in cases do
	local label, pressure, radius, kind = table.unpack(case)
	local origin = Vector3.new(index * 96, 128, 0)
	local function part(name, delta, size, density, anchored)
		local p = PH.part({ Name = label .. name, Position = origin + delta, Size = size, Anchored = anchored == true,
			CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0) })
		if not p.Anchored then p:SetNetworkOwner(nil) end
		PH.trace(p)
		return p
	end
	local near = part("Near", Vector3.new(2, 0, 0), Vector3.one * 2, 1)
	part("Far", Vector3.new(0, 5, 0), Vector3.one * 2, 1)
	part("Dense", Vector3.new(0, 0, 2), Vector3.one * 2, 4)
	part("Large", Vector3.new(-3, 0, 0), Vector3.one * 4, 1)
	part("Centre", Vector3.zero, Vector3.one, 1)
	part("OnEdge", Vector3.new(0, 0, -6), Vector3.one * 2, 1)
	part("Partial", Vector3.new(6.75, 0, 0), Vector3.one * 2, 1)
	part("Outside", Vector3.new(8, 0, 0), Vector3.one * 2, 1)
	part("Fixed", Vector3.new(1, 0, 0), Vector3.one, 1, true)
	local e = Instance.new("Explosion")
	e.Position, e.BlastPressure, e.BlastRadius = origin, pressure, radius
	e.DestroyJointRadiusPercent, e.ExplosionType = 0, kind
	PH.watch(e.Hit, label .. "-hit", function(p, distance)
		return string.format("%s %.8g %s", p.Name, distance, phase)
	end)
	PH.at(3, function()
		phase = "pre"
		e.Parent = workspace
		PH.note(label .. "-after-parent", near.AssemblyLinearVelocity.X)
	end)
	PH.at(4, function() PH.note(label .. "-next-pre", near.AssemblyLinearVelocity.X) end)
end
PH.run()
post:Disconnect()
heart:Disconnect()
