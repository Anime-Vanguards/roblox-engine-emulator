-- physics: frames=4 context=client tags=explosion,touch,geometry studio-version=0.747
workspace.Gravity = 0
PH.trace(PH.part({ Name = "Marker", Position = Vector3.new(0, 320, 32), Anchored = true }))
local cases = {
	{ "CylinderCorner", "Cylinder", Vector3.new(0, 2.85, 2.85) },
	{ "CylinderRim", "Cylinder", Vector3.new(0, 2.8, 2.8) },
	{ "CylinderTangent", "Cylinder", Vector3.new(4, 0, 0) },
	{ "CylinderBeyond", "Cylinder", Vector3.new(4.01, 0, 0) },
	{ "BlockCorner", "Block", Vector3.new(0, 2.85, 2.85) },
	{ "BallCorner", "Ball", Vector3.new(0, 2.85, 2.85) },
	{ "WedgeFront", "Wedge", Vector3.new(0, 3, -2) },
	{ "WedgeBack", "Wedge", Vector3.new(0, 3, 2) },
	{ "Muted", "Block", Vector3.new(0, 3, 0), true },
}
for index, case in cases do
	local label, kind, offset, muted = table.unpack(case)
	local centre = Vector3.new(index * 24, 128, 0)
	local p = PH.part({ ClassName = if kind == "Wedge" then "WedgePart" else "Part",
		Name = label, Position = centre, Size = Vector3.one * 4, Anchored = true, CanCollide = false })
	if kind ~= "Wedge" then p.Shape = Enum.PartType[kind] end
	if muted then p.CanQuery, p.CanTouch = false, false end
	local blast = Instance.new("Explosion")
	blast.Position, blast.BlastRadius, blast.BlastPressure = centre + offset, 2, 0
	PH.watch(blast.Hit, label, function(other, distance) return string.format("%s %.7g", other.Name, distance) end)
	PH.at(2, function() blast.Parent = workspace end)
end
local centre = Vector3.new(0, 128, 64)
local a = PH.part({ Name = "A", Position = centre, Size = Vector3.one * 2, Anchored = true, CanCollide = false })
local b = PH.part({ Name = "B", Position = centre + Vector3.xAxis, Size = Vector3.one * 2, Anchored = true, CanCollide = false })
PH.watch(a.Touched, "query-touch")
for _, value in { true, false } do
	a.CanQuery, b.CanQuery = value, value
	PH.note("query-" .. tostring(value), tostring(#a:GetTouchingParts()) .. "/" .. tostring(#b:GetTouchingParts()))
end
PH.run()
