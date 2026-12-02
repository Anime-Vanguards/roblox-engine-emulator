-- physics: frames=8 context=client tags=movers,torque,cadence studio-version=0.747
-- Compare the two measured cube births in one client frame and repeat them at a known step boundary.
local savedGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local index = 0
local single = Vector3.new(0, 5, 0)
local compound = Vector3.new(8, 24, -3)

local function cube(label, collide)
	index += 1
	local props = { Name = label, Position = Vector3.new(((index - 1) % 4) * 5, 64, math.floor((index - 1) / 4) * 5) }
	if not collide then props.CanCollide = false end
	local part = PH.part(props, group)
	part.Size = Vector3.one
	PH.trace(part, label)
	return part
end

local function drive(part, torque, explicit)
	local mover = Instance.new("Torque")
	mover.Attachment0 = Instance.new("Attachment", part)
	mover.Torque = torque
	if explicit then mover.RelativeTo = Enum.ActuatorRelativeTo.Attachment0 end
	mover.Parent = part
end

for _, collide in { false, true } do
	for _, explicit in { false, true } do
		for _, torque in { single, compound } do
			local label = (if collide then "solid" else "free") .. (if explicit then ".frame" else ".default")
				.. (if torque == single then ".single" else ".compound")
			drive(cube(label, collide), torque, explicit)
		end
	end
end

local existingSolid = cube("existing.solid", true)
local existingFree = cube("existing.free", false)
PH.at(3, function()
	drive(existingSolid, single, false)
	drive(existingFree, compound, true)
	drive(cube("new.solid", true), single, false)
	drive(cube("new.free", false), compound, true)
end)
PH.watch(game:GetService("RunService").PostSimulation, "dt", function(dt) return string.format("%.9g", dt) end)
PH.run()
group:Destroy()
workspace.Gravity = savedGravity
