-- physics: frames=4 context=client tags=explosion,filters,geometry studio-version=0.747
workspace.Gravity = 0
PH.trace(PH.part({ Name = "Marker", Position = Vector3.new(0, 320, 32), Anchored = true }))
local cases = {
	{ "QueryTouch", false, true, true },
	{ "QueryOnly", false, true, false },
	{ "TouchOnly", false, false, true },
	{ "Neither", false, false, false },
	{ "Collide", true, true, false },
}
local function fire(part, offset, radius)
	local e = Instance.new("Explosion")
	e.Position, e.BlastRadius, e.BlastPressure = part.Position + offset, radius, 0
	PH.watch(e.Hit, part.Name, function(other, distance) return string.format("%s %.7g", other.Name, distance) end)
	PH.at(2, function() e.Parent = workspace end)
end
for i, case in cases do
	local name, collide, query, touch = table.unpack(case)
	local p = PH.part({ Name = name, Position = Vector3.new(i * 32, 128, 0), Size = Vector3.one * 2,
		Anchored = true, CanCollide = collide })
	p.CanQuery, p.CanTouch = query, touch
	PH.note(name .. "-flags", tostring(p.CanCollide) .. " " .. tostring(p.CanQuery) .. " " .. tostring(p.CanTouch))
	fire(p, Vector3.new(0, 1.5, 0), 2)
end
for i, case in {
	{ "WorldCorner", Vector3.new(2.4, -1.25, 0) },
	{ "RotatedSide", Vector3.new(0, 2.1, 0) },
	{ "Far", Vector3.new(3.2, -1.25, 0) },
} do
	local name, offset = table.unpack(case)
	local p = PH.part({ Name = name, CFrame = CFrame.new(i * 32, 128, 32) * CFrame.Angles(0, 0, math.pi / 4),
		Size = Vector3.new(4, 1, 1), Anchored = true, CanCollide = false })
	fire(p, offset, 1.3)
end
PH.run()
