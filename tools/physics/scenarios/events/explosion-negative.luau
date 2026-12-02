-- physics: frames=6 context=server tags=explosion,joints,terrain studio-version=0.747
workspace.Gravity = 0
local terrain = workspace.Terrain
PH.trace(PH.part({ Name = "Marker", Position = Vector3.new(0, 300, 64), Anchored = true }))
local props = Instance.new("Explosion")
local kinds = {}
for _, item in Enum.ExplosionType:GetEnumItems() do table.insert(kinds, item.Name) end
PH.note("types", table.concat(kinds, " "))
local okAlias, alias = pcall(function() return Enum.ExplosionType.CratersAndDebris end)
PH.note("crater-alias", okAlias and alias == Enum.ExplosionType.Craters)
local function number(v)
	if v ~= v then return "nan" end
	if v == math.huge then return "inf" end
	if v == -math.huge then return "-inf" end
	return tostring(v)
end
for _, key in { "BlastRadius", "DestroyJointRadiusPercent", "BlastPressure" } do
	for _, v in { math.huge, -math.huge, 0/0 } do
		local ok = pcall(function() props[key] = v end)
		PH.note(key .. "-" .. number(v), tostring(ok) .. " " .. number(props[key]))
	end
end
for index, pressure in { -6080, 0, 6080 } do
	local centre = Vector3.new(index * 64, 128, 0)
	local label = tostring(pressure)
	terrain:FillBlock(CFrame.new(centre), Vector3.one * 16, Enum.Material.Rock)
	local function part(name, offset)
		local p = PH.part({ Name = name, Position = centre + offset, Size = Vector3.one * 2, CanCollide = false,
			CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0) })
		p:SetNetworkOwner(nil)
		return p
	end
	local free = part("Free", Vector3.xAxis * 3)
	local inner, outer = part("Inner", Vector3.yAxis * 3), part("Outer", Vector3.yAxis * 12)
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1, joint.Parent = inner, outer, inner
	local e = Instance.new("Explosion")
	e.Position, e.BlastRadius, e.BlastPressure = centre, 6, pressure
	e.DestroyJointRadiusPercent, e.ExplosionType = 1, Enum.ExplosionType.Craters
	PH.watch(e.Hit, label .. "-hit", function(p, distance) return string.format("%s %.7g", p.Name, distance) end)
	PH.at(2, function() e.Parent = workspace end)
	PH.at(4, function()
		local velocity = free.AssemblyLinearVelocity
		PH.note(label .. "-velocity", string.format("%.9g %.9g %.9g", velocity.X, velocity.Y, velocity.Z))
		PH.note(label .. "-joint", if joint.Parent then "held" else "removed")
		local _, cells = terrain:ReadVoxels(Region3.new(centre - Vector3.one * 8, centre + Vector3.one * 8), 4)
		if type(cells) == "table" then
			local sum = 0
			for _, plane in ipairs(cells) do
				for _, line in ipairs(plane) do
					for _, cell in ipairs(line) do sum += cell end
				end
			end
			PH.note(label .. "-occupancy", sum)
		end
	end)
	PH.at(6, function() terrain:FillBlock(CFrame.new(centre), Vector3.one * 16, Enum.Material.Air) end)
end
PH.run()
