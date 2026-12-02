-- physics: frames=20 context=server tags=movers,legacy,rocket,terminal-speed studio-version=0.747
local oldGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local diagonal = Vector3.new(1, 0, -1).Unit
local arms = {}
for i, setup in {
	{ "diagonalExact", diagonal, 30, 0 },
	{ "diagonalBelow", diagonal, 29.99999, 0 },
	{ "diagonalAbove", diagonal, 30.00001, 0 },
	{ "diagonalSlower", diagonal, 29.99, 0 },
	{ "diagonalTinyFactor", diagonal, 30, 0.001 },
	{ "diagonalFullFactor", diagonal, 30, 1 },
	{ "axialExact", -Vector3.zAxis, 30, 0 },
	{ "axialBelow", -Vector3.zAxis, 29.99999, 0 },
} do
	local label, direction, speed, factor = table.unpack(setup)
	local origin = Vector3.new(0, 100 + i * 6, 0)
	local p = PH.part({
		Name = label,
		Position = origin,
		Size = Vector3.one * 2,
		CanCollide = false,
		CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	p:SetNetworkOwner(nil)
	local mover = Instance.new("RocketPropulsion")
	mover.TargetOffset, mover.TargetRadius = origin + 100 * direction, 1
	mover.MaxSpeed, mover.MaxThrust, mover.CartoonFactor = 30, 4000, factor
	mover.TurnP, mover.TurnD, mover.MaxTorque = 64, 16, Vector3.one * 16
	mover.Parent = p
	local function observe()
		if not p.Parent then
			PH.note(label, "unparented")
			return
		end
		-- Text preserves a partially non-finite state through the capture's JSON transport.
		local values = { p.CFrame:GetComponents() }
		for _, v in { p.AssemblyLinearVelocity, p.AssemblyAngularVelocity } do
			table.insert(values, v.X)
			table.insert(values, v.Y)
			table.insert(values, v.Z)
		end
		for k, value in values do
			values[k] = if value ~= value then "nan" else string.format("%.9g", value)
		end
		PH.note(label, table.concat(values, " "))
	end
	PH.watch(p.AncestryChanged, label .. ".parent", function(_, parent)
		return if parent then parent.ClassName else "nil"
	end)
	PH.watch(p.Destroying, label .. ".destroy")
	PH.at(3, function()
		p.AssemblyLinearVelocity = direction * speed
		mover:Fire()
	end)
	table.insert(arms, observe)
end
for f = 2, 20 do
	PH.at(f, function()
		for _, observe in arms do observe() end
	end)
end
PH.run()
group:Destroy()
workspace.Gravity = oldGravity
