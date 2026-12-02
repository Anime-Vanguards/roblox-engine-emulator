-- physics: frames=210 context=client tags=contact,sleep,constraint studio-version=0.747
-- Only one free body exists in each interval. Both mechanisms start at their gravity equilibrium.
workspace.Gravity = 196.2
PH.note("empty", workspace:GetNumAwakeParts())
local function anchor(x)
	return PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one,
		Position = Vector3.new(x, 15, 0) })
end
local function attach(part, offset)
	local a = Instance.new("Attachment")
	a.Position = offset
	a.Axis = Vector3.yAxis
	a.SecondaryAxis = Vector3.zAxis
	a.Parent = part
	return a
end
local function bind(class, mount, load, offset)
	local joint = Instance.new(class)
	joint.Attachment0 = attach(mount, Vector3.zero)
	joint.Attachment1 = attach(load, offset)
	if class == "RopeConstraint" then joint.Length = 6 end
	joint.Parent = mount
end
local doorMount, ropeMount = anchor(-10), anchor(10)
local door, bob
PH.at(3, function()
	door = PH.part({ CanCollide = false, Size = Vector3.new(4, 6, 0.5), Position = Vector3.new(-8, 15, 0) })
	bind("HingeConstraint", doorMount, door, Vector3.new(-2, 0, 0))
	PH.trace(door, "door")
end)
PH.at(98, function() door:Destroy() end)
PH.at(106, function()
	bob = PH.part({ CanCollide = false, Size = Vector3.one * 2, Position = Vector3.new(10, 9, 0) })
	bind("RopeConstraint", ropeMount, bob, Vector3.zero)
	PH.trace(bob, "bob")
end)
local elapsed = 0
local count = PH.watch(game:GetService("RunService").PostSimulation, "awake", function(dt)
	elapsed += dt
	return string.format("%d %d %.9g", PH.frame(), workspace:GetNumAwakeParts(), elapsed)
end)
PH.run(210)
count:Disconnect()
