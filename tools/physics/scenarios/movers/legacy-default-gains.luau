-- physics: frames=90 context=server tags=movers,legacy,position,defaults studio-version=0.747
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
for i, setup in {
	{ "defaults" },
	{ "highCap", nil, 1e8 },
	{ "d240", 240, 1e8 },
	{ "d480", 480, 1e8 },
	{ "d960", 960, 1e8 },
} do
	local origin = Vector3.new(0, 60, i * 6)
	local part = PH.part({
		Name = setup[1],
		Size = Vector3.one * 2,
		Position = origin,
		CanCollide = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	part:SetNetworkOwner(nil)
	local drive = Instance.new("BodyPosition")
	if setup[2] then drive.D = setup[2] end
	if setup[3] then drive.MaxForce = Vector3.one * setup[3] end
	drive.Position = origin + Vector3.xAxis * 3
	drive.Parent = part
	PH.trace(part, setup[1])
	PH.at(46, function()
		drive.Position = origin - Vector3.xAxis
	end)
end
PH.run()
group:Destroy()
workspace.Gravity = oldGravity
