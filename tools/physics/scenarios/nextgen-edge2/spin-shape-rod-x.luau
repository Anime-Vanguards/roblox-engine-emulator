-- physics: frames=16 context=server tags=spin,rate,geometry
-- Compare free cuboids spinning about X at six speeds from 46.4 to 100 rad/s.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

for index, speed in { 46.4, 46.5, 50, 90, 93, 100 } do
	local body = PH.part({
		Name = "Spin" .. index,
		Shape = Enum.PartType.Block,
		Size = Vector3.new(4, 1, 1),
		Position = Vector3.new(index * 10, 30, 0),
		CanCollide = false,
	})
	PH.trace(body)
	PH.at(5, function()
		body.AssemblyAngularVelocity = Vector3.xAxis * speed
	end)
end

PH.run()
