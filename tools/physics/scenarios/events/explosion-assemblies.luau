-- physics: frames=9 context=server tags=explosion,assemblies studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local phase = "setup"
local post = run.PostSimulation:Connect(function() phase = "post" end)
local heart = run.Heartbeat:Connect(function() phase = "heartbeat" end)
local cases = {
	-- Offsets are relative to the blast. The last three fields are B's density, the pressure and the radius.
	{ "Axial", Vector3.new(2, 0, 0), Vector3.new(6, 0, 0), 1, 6080, 8 },
	{ "HeavyB", Vector3.new(2, 0, 0), Vector3.new(6, 0, 0), 4, 6080, 8 },
	{ "Opposed", Vector3.new(-3, 0, 0), Vector3.new(3, 0, 0), 1, 6080, 8 },
	{ "Angled", Vector3.new(2, 0, 0), Vector3.new(0, 6, 0), 1, 6080, 8 },
	{ "OneHit", Vector3.new(2, 0, 0), Vector3.new(0, 6, 0), 1, 6080, 3 },
	{ "Double", Vector3.new(2, 0, 0), Vector3.new(0, 6, 0), 1, 12160, 3 },
	{ "Quiet", Vector3.new(2, 0, 0), Vector3.new(0, 6, 0), 1, 0, 8 },
}
for index, case in cases do
	local name, da, db, density, pressure, radius = table.unpack(case)
	local origin = Vector3.new(index * 38, 120, 0)
	local function part(suffix, offset, rho)
		local p = PH.part({ Name = name .. suffix, Size = Vector3.one * 2, Position = origin + offset,
			CustomPhysicalProperties = PhysicalProperties.new(rho, 0, 0) })
		PH.trace(p)
		return p
	end
	local a, b = part("A", da, 1), part("B", db, density)
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1, joint.Parent = a, b, a
	a:SetNetworkOwner(nil)
	local e = Instance.new("Explosion")
	e.Position, e.BlastPressure, e.BlastRadius = origin, pressure, radius
	e.DestroyJointRadiusPercent, e.ExplosionType = 0, Enum.ExplosionType.NoCraters
	PH.watch(e.Hit, name .. "-hit", function(target, distance)
		return string.format("%s %.7g %s", target.Name, distance, phase)
	end)
	PH.note(name .. "-mass", string.format("%.7g %.7g %.7g", a.Mass, b.Mass, a.AssemblyMass))
	PH.at(3, function()
		phase = "pre"
		e.Parent = workspace
	end)
	for _, f in { 3, 4, 5 } do
		PH.at(f, function()
			PH.note(name .. "-pre", tostring(a.AssemblyLinearVelocity) .. " / " .. tostring(b.AssemblyAngularVelocity))
		end)
	end
end
PH.run()
post:Disconnect()
heart:Disconnect()
