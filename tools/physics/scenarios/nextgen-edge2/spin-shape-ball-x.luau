-- physics: frames=16 context=server tags=spin,rate,geometry
-- Compare free spheres across two angular-rate transitions after a PH5 spin write.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local function spinAtFive(name, diameter, position, speed)
	local body = PH.part({
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * diameter,
		Position = position,
		CanCollide = false,
	})
	PH.trace(body)
	PH.at(5, function()
		body.AssemblyAngularVelocity = Vector3.xAxis * speed
	end)
end

for index, speed in { 46.4, 46.5, 50, 90, 93, 100 } do
	spinAtFive("Spin" .. index, 2, Vector3.new(index * 10, 30, 0), speed)
end

for index, speed in { 46.6, 46.9, 47, 47.11, 47.13, 47.25, 48 } do
	spinAtFive("Lower" .. index, 1, Vector3.new(index * 10, 30, 10), speed)
	spinAtFive("Upper" .. index, 1, Vector3.new(index * 10, 30, 20), 2 * speed)
end

PH.run()
