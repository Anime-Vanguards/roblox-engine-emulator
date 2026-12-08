-- physics: frames=120 context=server tags=legacy,joints
-- A Rotate made by hand between an anchored Top and a free part, each case in its own spot. vertical: the Hang under Top on
-- a Rotate whose axis (C0's Z) points down, spun (2, 5, 0) rad/s at frame 10. reversed: the same with Part0 the Hang and
-- Part1 the Top. pendulum: a 1x4x1 bar on a Rotate whose axis is X, started 0.6 rad off hanging straight, swinging under
-- gravity. disabled: vertical with Enabled false (the Hang falls). in-joints-service: vertical with the Rotate in
-- JointsService. Notes give each Rotate's Active at frame 1 and at the end.
local V = Vector3.new
workspace.Gravity = 196.2
local down = CFrame.Angles(math.pi / 2, 0, 0)
local alongX = CFrame.Angles(0, math.pi / 2, 0)
local rotates, hangs = {}, {}
local function vertical(name, x, reversed, enabled, parent)
	local top = PH.part({ Name = name .. "Top", Size = V(4, 1, 4), CFrame = CFrame.new(x, 20, 0), Anchored = true })
	local hang = PH.part({ Name = name .. "Hang", Size = V(2, 1, 2), CFrame = CFrame.new(x, 19, 0) })
	local r = Instance.new("Rotate")
	r.Name = name
	if reversed then
		r.Part0, r.Part1 = hang, top
		r.C0, r.C1 = CFrame.new(0, 0.5, 0) * down, CFrame.new(0, -0.5, 0) * down
	else
		r.Part0, r.Part1 = top, hang
		r.C0, r.C1 = CFrame.new(0, -0.5, 0) * down, CFrame.new(0, 0.5, 0) * down
	end
	if enabled == false then
		r.Enabled = false
	end
	r.Parent = parent or top
	rotates[name], hangs[name] = r, hang
	PH.trace(hang, name)
end
vertical("vertical", -16, false)
vertical("reversed", -8, true)
vertical("disabled", 8, false, false)
vertical("in-joints-service", 16, false, true, game:GetService("JointsService"))
do
	local top = PH.part({ Name = "pendulumTop", Size = V(1, 1, 1), CFrame = CFrame.new(0, 20, 0), Anchored = true })
	local c0, c1 = alongX, CFrame.new(0, 3, 0) * alongX
	local bar = PH.part({ Name = "pendulumBar", Size = V(1, 4, 1), CFrame = top.CFrame * c0 * CFrame.Angles(0, 0, 0.6) * c1:Inverse() })
	local r = Instance.new("Rotate")
	r.Name = "pendulum"
	r.Part0, r.Part1, r.C0, r.C1 = top, bar, c0, c1
	r.Parent = top
	rotates.pendulum = r
	PH.trace(bar, "pendulum")
end
local function actives(label)
	local names = {}
	for name in rotates do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		PH.note(label .. ":" .. name, tostring(rotates[name].Active))
	end
end
PH.at(1, function() actives("active-f1") end)
PH.at(10, function()
	for _, name in { "vertical", "reversed", "disabled", "in-joints-service" } do
		hangs[name].AssemblyAngularVelocity = V(2, 5, 0)
	end
end)
PH.run()
actives("active-end")
