-- physics: frames=145 context=server tags=domino,spiral,chaotic
-- A gap on the outside arm interrupts one of two counterpropagating domino fronts.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
local angle = 0
local first, last
for i = 1, 58 do
	local radius = 4 + angle * 0.6
	local x, z = radius * math.cos(angle), radius * math.sin(angle)
	if i ~= 45 and i ~= 46 and i ~= 47 then
		local p = block("Tile", x, 1.5, z, V(0.35, 3, 1.5))
		local tangent = angle + math.atan2(radius, 0.6)
		p.CFrame = CFrame.new(x, 1.5, z) * CFrame.Angles(0, -tangent, 0)
		if i == 1 then first = p end
		if i == 58 then last = p end
		if i == 1 or i == 18 or i == 31 or i == 44 or i == 58 then PH.trace(p, "Tile" .. i) end
	end
	angle += 1.12 / radius
end
first.AssemblyAngularVelocity = first.CFrame:VectorToWorldSpace(V(0, 0, -7))
last.AssemblyAngularVelocity = last.CFrame:VectorToWorldSpace(V(0, 0, 7))
PH.run()
