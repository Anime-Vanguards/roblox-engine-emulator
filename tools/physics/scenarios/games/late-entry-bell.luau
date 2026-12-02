-- physics: frames=100 context=server tags=idle,spawn,contact,release studio-version=0.747
-- An empty playfield gains a bell and two tokens during play. The falling ball rings the bell and releases the second token into a tray.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local initialDynamics, rang, caught = 0, false, false
local token

PH.at(25, function()
	for _, object in workspace:GetDescendants() do
		if object:IsA("BasePart") and not object.Anchored then initialDynamics += 1 end
	end
	local bell = PH.part({ Name = "Bell", Size = V(5, 1, 5), Position = V(-3, 3.5, 0), Anchored = true })
	local tray = PH.part({ Name = "Tray", Size = V(6, 1, 5), Position = V(4, -0.5, 0), Anchored = true })
	local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(1.6, 1.6, 1.6), Position = V(-3, 12, 0) })
	token = PH.part({ Name = "Token", Size = V(1.5, 1.5, 1.5), Position = V(4, 8, 0), Anchored = true })
	PH.watch(bell.Touched, "bell", function(other)
		if other == ball and not rang then
			rang = true
			token.Anchored = false
		end
		return other.Name
	end)
	PH.watch(tray.Touched, "tray", function(other)
		if other == token then caught = true end
		return other.Name
	end)
	PH.trace(ball, "ball")
	PH.trace(token, "token")
end)

PH.at(100, function()
	PH.note("initial-dynamics", initialDynamics)
	PH.note("rang", if rang then 1 else 0)
	PH.note("caught", if caught then 1 else 0)
	PH.note("token-height", token.Position.Y)
end)
PH.run(100)
