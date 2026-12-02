-- physics: frames=5 context=server tags=fallen,properties studio-version=0.747
workspace.Gravity = 0
local nan = 0 / 0
local function components(cf)
	return string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g", cf:GetComponents())
end
local function vector(v) return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z) end
local function rotated(x) return CFrame.new(x, 128, 12) * CFrame.Angles(0.3, -0.5, 0.2) end
local function target(kind, x)
	if kind == "badX" then return CFrame.new(nan, 128, 12) end
	if kind == "badY" then return CFrame.new(x, nan, 12) end
	if kind == "badZ" then return CFrame.new(x, 128, nan) end
	if kind == "infiniteX" then return CFrame.new(math.huge, 128, 12) end
	if kind == "partial" then return CFrame.new(x, 128, 12, 1, nan, 0, 0, 1, 0, 0, 0, 1) end
	return CFrame.new(x, 128, 12, nan, nan, nan, nan, nan, nan, nan, nan, nan)
end

PH.trace(PH.part({ Name = "Marker", Position = Vector3.new(0, 240, 32), Anchored = true }))
local cases = {
	{ "X", "badX" }, { "Y", "badY" }, { "Z", "badZ" }, { "InfiniteX", "infiniteX" },
	{ "Rotation", "rotation" }, { "MatrixEntry", "partial" }, { "AnchoredX", "badX", true },
	{ "AnchoredRotation", "rotation", true }, { "Repaired", "repair" },
	{ "Linear", "linear" }, { "Angular", "angular" }, { "InfiniteLinear", "infiniteLinear" },
}
for index, case in cases do
	local name, kind, anchored = table.unpack(case)
	local x = index * 12
	local part = PH.part({ Name = name, CFrame = rotated(x), Size = Vector3.one * 2,
		Anchored = anchored == true, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) })
	if not anchored then part:SetNetworkOwner(nil) end
	PH.watch(part.AncestryChanged, name .. "-parent", function(_, parent) return if parent then parent.Name else "-" end)
	PH.watch(part.Destroying, name .. "-destroy", function() return "destroy" end)
	local function read(stage)
		PH.note(name .. "-" .. stage, table.concat({
			if part.Parent then part.Parent.Name else "-", components(part.CFrame),
			vector(part.AssemblyLinearVelocity), vector(part.AssemblyAngularVelocity),
		}, " "))
	end
	PH.at(2, function()
		local original = part.CFrame
		if kind == "linear" or kind == "infiniteLinear" then
			part.AssemblyLinearVelocity = Vector3.new(1, 2, 3)
			local value = Vector3.new(9, if kind == "linear" then nan else math.huge, 6)
			PH.note(name .. "-input", vector(value))
			part.AssemblyLinearVelocity = value
		elseif kind == "angular" then
			part.AssemblyAngularVelocity = Vector3.new(1, 2, 3)
			local value = Vector3.new(9, nan, 6)
			PH.note(name .. "-input", vector(value))
			part.AssemblyAngularVelocity = value
		else
			local value = target(kind, x)
			PH.note(name .. "-input", components(value))
			part.CFrame = value
			if kind == "repair" then part.CFrame = original end
		end
		read("write")
	end)
	PH.at(3, function()
		read("next")
		if not part.Parent then part.Parent = game:GetService("ReplicatedStorage") end
	end)
	PH.at(4, function() read("retained") end)
end
PH.run()
