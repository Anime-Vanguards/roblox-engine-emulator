-- physics: frames=120 context=server tags=movers,linear-velocity,force,platform,knockback studio-version=0.747
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local root = Instance.new("Folder", workspace)
local platform = PH.part({
	Name = "Platform",
	Size = Vector3.new(4, 0.5, 4),
	Position = Vector3.new(0, 60, 0),
	CanCollide = false,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
}, root)
platform:SetNetworkOwner(nil)
local attachment = Instance.new("Attachment", platform)
local drive = Instance.new("LinearVelocity")
drive.Attachment0 = attachment
drive.RelativeTo = Enum.ActuatorRelativeTo.World
drive.VectorVelocity = Vector3.zero
drive.MaxForce = 10
drive.Parent = platform
local load = Instance.new("VectorForce")
load.Attachment0 = attachment
load.RelativeTo = Enum.ActuatorRelativeTo.World
load.ApplyAtCenterOfMass = true
load.Force = Vector3.new(12, 0, 16)
load.Parent = platform
PH.trace(platform, "platform")
PH.at(31, function()
	drive.MaxForce = 40
end)
PH.at(51, function()
	platform:ApplyImpulse(Vector3.new(-4, 0, 3) * platform.AssemblyMass)
end)
PH.at(76, function()
	drive.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	drive.MaxAxesForce = Vector3.new(12, 0, 0)
end)
PH.at(101, function()
	drive.Enabled = false
	load.Enabled = false
end)
PH.run()
root:Destroy()
workspace.Gravity = oldGravity
