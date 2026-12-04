-- physics: frames=120 context=client tags=quasi-games,client,scripted-motion,unanchor,velocity,tumble
-- Three 1x2x1 canisters fly anchored along scripted parabolic arcs (CFrame written every frame, spinning about X), each toward a point 24 studs away over 1.5 s. At 40 % of the flight (PH36) each is unanchored, made solid and given its flight's average velocity, then lands and tumbles on the floor. Arc heights 6, 10 and 14.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local flight = 1.5
local cans = {}
for i, height in { 6, 10, 14 } do
	local start = V(-12, 1, (i - 2) * 12)
	local goal = start + V(24, 0, 0)
	local c = PH.part({ Name = "Canister" .. i, Shape = Enum.PartType.Cylinder, Size = V(2, 1, 1), CFrame = CFrame.new(start), Anchored = true, CanCollide = false })
	PH.trace(c)
	table.insert(cans, { part = c, start = start, goal = goal, height = height })
end
local function pose(can, t)
	local a = t / flight
	local p = can.start:Lerp(can.goal, a) + V(0, 4 * can.height * a * (1 - a), 0)
	return CFrame.new(p) * CFrame.Angles(t * 12, 0, 0)
end
for f = 1, 35 do
	PH.at(f, function()
		for _, can in cans do can.part.CFrame = pose(can, f / 60) end
	end)
end
PH.at(36, function()
	for _, can in cans do
		can.part.CFrame = pose(can, 36 / 60)
		can.part.Anchored = false
		can.part.CanCollide = true
		can.part.AssemblyLinearVelocity = (can.goal - can.start) / flight
	end
end)
PH.run()
