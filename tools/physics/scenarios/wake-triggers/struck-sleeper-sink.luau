-- physics: frames=110 context=server tags=sleep,wake,impact,struck-sleeper
-- Struck-sleeper sink probe (CORE-O, L6). Studio sinks a sleeper struck from above into its anchored support for one step:
-- wake-triggers/moved-load r0 (support 0.22 stud), FRICTION-O's fo-probe/hold-knock (plate 0.018 r1, 0.055 r3). It keeps
-- the floor under a ball struck sideways (games/pool-break, corner ball f42: vy -0.004, spin as with its floor contact).
-- r-engine sinks none of them. Three candidate rules, and the rows that separate them:
--   H1 the striker already overlaps the sleeper when it arrives: the sleeper steps once without its anchored contacts.
--   H2 a pose write on a sleeping load drops the contacts of the sleeping support under it until it wakes.
--   H3 the waking impulse acts on the sleeper without its anchored contacts; gravity stays held.
-- A loads lifted 0.3 to 1.7 studs by CFrame onto sleeping supports (H2, H3 sink every lane; H1 only overlapping ones).
-- B the same with the support on a sleeping dynamic plate (anchored contacts only, or every contact?).
-- C balls rolled at 20 to 80 studs/s into a sleeping ball touching a second one (H1 overlap without a vertical strike).
-- D anchored boxes released 1 to 4 studs above sleeping supports, no pose write (H3 sinks; H2 doesn't).
-- E a load moved 5 studs off its support, then a sleeping ball rolled into the support at f85 (H2 sinks; H1, H3 don't),
--   with unmoved and unstruck controls. Every body is traced; residues 0 to 3 (the sink depends on residue).
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(80, 2, 60), Position = V(0, -1, 0), Anchored = true })
local lifts, rolls, plates = {}, {}, {}

for i, lift in { 0.3, 0.4, 0.5, 0.6, 0.8, 1.0, 1.3, 1.7 } do
	local x = -35 + (i - 1) * 6.5
	PH.trace(PH.part({ Name = "ASupport" .. lift, Size = V(2, 2, 2), Position = V(x, 1, -20) }))
	local load = PH.part({ Name = "ALoad" .. lift, Size = V(2, 2, 2), Position = V(x, 3, -20) })
	PH.trace(load)
	table.insert(lifts, { load, lift })
end

for i, lift in { 0.3, 0.4, 0.5, 0.6 } do
	local x = -35 + (i - 1) * 9
	local plate = PH.part({ Name = "BPlate" .. lift, Size = V(6, 1, 6), Position = V(x, 0.5, -8) })
	PH.trace(plate)
	table.insert(plates, plate)
	PH.trace(PH.part({ Name = "BSupport" .. lift, Size = V(2, 2, 2), Position = V(x, 2, -8) }))
	local load = PH.part({ Name = "BLoad" .. lift, Size = V(2, 2, 2), Position = V(x, 4, -8) })
	PH.trace(load)
	table.insert(lifts, { load, lift })
end

for i, lane in { { 20, 0.3 }, { 20, 0.9 }, { 40, 0.3 }, { 40, 0.9 }, { 60, 0.3 }, { 60, 0.9 }, { 80, 0.3 }, { 80, 0.9 } } do
	local speed, gap = lane[1], lane[2]
	local z = 2 + (i - 1) * 3
	local tag = speed .. "-" .. gap
	local striker = PH.part({ Name = "CStriker" .. tag, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(-38, 1, z) })
	PH.trace(striker)
	PH.trace(PH.part({ Name = "CStruck" .. tag, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(-36 + gap, 1, z) }))
	PH.trace(PH.part({ Name = "CRack" .. tag, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(-34 + gap, 1, z) }))
	table.insert(rolls, { striker, speed })
end

local drops = {}
for i, height in { 1, 2, 3, 4 } do
	local x = 10 + (i - 1) * 6.5
	PH.trace(PH.part({ Name = "DSupport" .. height, Size = V(2, 2, 2), Position = V(x, 1, 8) }))
	local box = PH.part({ Name = "DDrop" .. height, Size = V(2, 2, 2), Position = V(x, 3 + height, 8), Anchored = true })
	PH.trace(box)
	table.insert(drops, box)
end

-- E: does the pose write itself drop the sleeping support's floor contact? Each support's load is moved 5 studs aside
-- (or not), and a sleeping ball beside the support is rolled into it at f85 (or not). A support that lost its floor
-- contact falls a gravity step when the ball wakes it.
local moved, strikes = {}, {}
for i, lane in { { true, true }, { false, true }, { true, false }, { false, false } } do
	local x = 17 + (i - 1) * 7
	local tag = (lane[1] and "Moved" or "Kept") .. (lane[2] and "Struck" or "Still")
	PH.trace(PH.part({ Name = "ESupport" .. tag, Size = V(2, 2, 2), Position = V(x, 1, -20) }))
	local load = PH.part({ Name = "ELoad" .. tag, Size = V(2, 2, 2), Position = V(x, 3, -20) })
	PH.trace(load)
	local ball = PH.part({ Name = "EBall" .. tag, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(x - 3, 1, -20) })
	PH.trace(ball)
	if lane[1] then table.insert(moved, load) end
	if lane[2] then table.insert(strikes, ball) end
end

PH.at(75, function()
	for _, load in moved do load.CFrame = load.CFrame + V(0, 0, 5) end
	for _, lane in lifts do
		local box, lift = lane[1], lane[2]
		box.CFrame = box.CFrame + V(0, lift, 0)
	end
	for _, lane in rolls do lane[1].AssemblyLinearVelocity = V(lane[2], 0, 0) end
	for _, box in drops do box.Anchored = false end
end)

PH.at(85, function()
	for _, ball in strikes do ball.AssemblyLinearVelocity = V(10, 0, 0) end
end)

PH.run()
