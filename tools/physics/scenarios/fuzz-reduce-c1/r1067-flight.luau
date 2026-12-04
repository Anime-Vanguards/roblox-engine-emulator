-- physics: frames=12 context=server tags=fuzz,reduction,filter studio-version=0.747
local groups = game:GetService("PhysicsService")
groups:RegisterCollisionGroup("FuzzBody")
groups:RegisterCollisionGroup("FuzzFloor")
local ok, problem = pcall(function()
	groups:CollisionGroupSetCollidable("FuzzBody", "FuzzFloor", false)
	workspace.Gravity = 96
	local body = PH.part({ Name = "body", ClassName = "TrussPart", Material = Enum.Material.Metal, CollisionGroup = "FuzzBody" })
	body.Size = Vector3.new(2, 16, 2)
	body.CFrame = CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(5), math.rad(-15), math.rad(5))
	body:SetNetworkOwner(nil)
	PH.trace(body, "body")
	body.AssemblyLinearVelocity = Vector3.new(0, -12, 0)
	PH.run()
end)
groups:UnregisterCollisionGroup("FuzzFloor")
groups:UnregisterCollisionGroup("FuzzBody")
if not ok then error(problem, 0) end
