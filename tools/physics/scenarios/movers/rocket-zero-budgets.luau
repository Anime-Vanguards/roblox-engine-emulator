-- physics: frames=12 context=server tags=movers,legacy,rocket,limits studio-version=0.747
local previousGravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local cases = {
	-- The last three columns are the initial X speed, goal distance and CartoonFactor.
	{ "control", 30, 16, 0, 100, 0.7 },
	{ "zeroSpeedRest", 0, 16, 0, 100, 0.7 },
	{ "zeroSpeedMoving", 0, 16, 4, 100, 0.7 },
	{ "zeroSpeedThrustHeading", 0, 16, 0, 100, 0 },
	{ "zeroThrustRest", 30, 0, 0, 100, 0.7 },
	{ "zeroThrustMoving", 30, 0, 4, 100, 0 },
	{ "coincidentRest", 30, 16, 0, 0, 0.7 },
	{ "coincidentMoving", 30, 16, 4, 0, 0.7 },
	{ "coincidentGoalHeading", 30, 16, 0, 0, 1 },
}
local function component(x)
	return if x ~= x then "nan" else string.format("%.9g", x)
end
for index, case in cases do
	local name, speed, thrust, initial, distance, cartoon = table.unpack(case)
	local origin = Vector3.new(0, 100 + 6*index, 0)
	local part = PH.part({
		Name = name, Position = origin, Size = Vector3.one*2, CanCollide = false, CanTouch = false,
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0),
	}, group)
	part:SetNetworkOwner(nil)
	local drive = Instance.new("RocketPropulsion", part)
	drive.MaxSpeed, drive.MaxThrust, drive.CartoonFactor = speed, thrust, cartoon
	drive.TargetOffset, drive.TargetRadius = origin + distance*Vector3.xAxis, 1
	drive.TurnP, drive.TurnD = 64, 16
	PH.note(name .. ".limits", string.format("%g %g", drive.MaxSpeed, drive.MaxThrust))
	PH.watch(drive.ReachedTarget, name .. ".reached")
	PH.watch(part.AncestryChanged, name .. ".parent", function(_, parent) return if parent then parent.ClassName else "nil" end)
	PH.at(3, function()
		part.AssemblyLinearVelocity = initial*Vector3.xAxis
		drive:Fire()
	end)
	for frame = 2,12 do
		PH.at(frame, function()
			if not part.Parent then
				PH.note(name, "unparented")
				return
			end
			PH.note(name, table.concat({component(part.Position.X), component(part.AssemblyLinearVelocity.X),
				component(part.CFrame.LookVector.X), component(part.AssemblyAngularVelocity.Y)}, " "))
		end)
	end
end
PH.run()
group:Destroy()
workspace.Gravity = previousGravity
