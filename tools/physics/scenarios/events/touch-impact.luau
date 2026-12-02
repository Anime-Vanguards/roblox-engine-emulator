-- physics: frames=12 context=server tags=touch,contact studio-version=0.747
workspace.Gravity = 24
local groups = game:GetService("PhysicsService")
groups:RegisterCollisionGroup("ImpactBody")
groups:RegisterCollisionGroup("ImpactFloor")
groups:CollisionGroupSetCollidable("ImpactBody", "ImpactFloor", true)

local cases = {
	{ "Cube1", 1, -30, 0.05 },
	{ "Cube2", 2, -30, 0.05 },
	{ "Cube4", 4, -30, 0.05 },
	{ "Sphere1", 1, -30, 0.05, "ball" },
	{ "Sphere2", 2, -30, 0.05, "ball" },
	{ "Slow", 1, -6, 0.05 },
	{ "Still", 1, 0, 0.05 },
	{ "Outgoing", 1, 30, 0.05 },
	{ "Deep", 1, -30, 0.2 },
	{ "StartsAbove", 1, -30, -0.2 },
	{ "BornLater", 1, -30, 0.05, "late" },
	{ "MovedLater", 1, -30, 0.05, "move" },
	{ "LiftedLater", 1, 30, 0.05, "lift" },
	{ "Grouped", 1, -30, 0.05, "group" },
	{ "ApproachingCube", 1, -30, -2 },
	{ "ApproachingSphere", 2, -30, -2, "ball" },
}

for i, case in cases do
	local name, size, speed, depth, mode = table.unpack(case)
	local x, top = i * 18, 60
	local width = math.max(4, size * 2)
	PH.part({
		Name = name .. "Floor",
		Anchored = true,
		CollisionGroup = if mode == "group" then "ImpactFloor" else "Default",
		Size = Vector3.new(width, 1, width),
		Position = Vector3.new(x, top - 0.5, 0),
	})
	local centre = Vector3.new(x, top + size * 0.5 - depth, 0)
	local function spawnBody()
		local body = PH.part({
			Name = name,
			CollisionGroup = if mode == "group" then "ImpactBody" else "Default",
			Shape = if mode == "ball" then Enum.PartType.Ball else Enum.PartType.Block,
			Size = Vector3.one * size,
			Position = if mode == "move" then centre + Vector3.yAxis * 8 else centre,
		})
		body:SetNetworkOwner(nil)
		PH.trace(body, name)
		PH.watch(body.Touched, name .. "-begin", function(other) return other.Name end)
		PH.watch(body.TouchEnded, name .. "-end", function(other) return other.Name end)
		local velocity = Vector3.yAxis * speed
		if mode == "move" then
			PH.at(5, function()
				body.CFrame = CFrame.new(centre)
				body.AssemblyLinearVelocity = velocity
			end)
		elseif mode == "lift" then
			PH.at(5, function() body.AssemblyLinearVelocity = velocity end)
		else
			body.AssemblyLinearVelocity = velocity
		end
	end
	if mode == "late" then PH.at(5, spawnBody) else spawnBody() end
end

PH.run()
groups:UnregisterCollisionGroup("ImpactFloor")
groups:UnregisterCollisionGroup("ImpactBody")
