-- physics: frames=8 context=client tags=movers,linearvelocity,stepping studio-version=0.747
-- The first arm retains FUZZ 384's drive and shape. A force along Z measures each
-- other body's physical advances independently of its world XY drive.
local gravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local x, y, z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local zero = Vector3.zero
local offset = Vector3.new(-0.5, 0, 0.5)
local centre = Vector3.new(0.0625, -0.05, -0.1875)
local rotation = CFrame.Angles(0, math.rad(-45), math.rad(90))
local bodies = {}

local function arm(name, opts)
	local index = #bodies
	local body = PH.part({
		Name = name, ClassName = opts.box and "Part" or "CornerWedgePart",
		CanCollide = false, Material = Enum.Material.Ice,
		CustomPhysicalProperties = PhysicalProperties.new(opts.density or 0.1, 0.125, 1, 0, 50),
	}, group)
	body.Size = Vector3.new(0.5, 0.2, 1.5)
	body.CFrame = CFrame.new(0, 12, 8*index) * (opts.rotation or rotation)
	PH.trace(body, name)
	table.insert(bodies, body)
	local attachment = Instance.new("Attachment", body)
	attachment.Position = opts.point or offset
	attachment.Orientation = Vector3.new(-15, 0, 0)
	if name ~= "seed" then
		local force = Instance.new("BodyForce")
		force.Force = z * (24 * body.AssemblyMass)
		force.Parent = body
		if opts.drift then body.AssemblyLinearVelocity = z * opts.drift end
	end
	local function install()
		local drive = Instance.new("LinearVelocity")
		drive.Attachment0 = attachment
		drive.VelocityConstraintMode = opts.line and Enum.VelocityConstraintMode.Line or Enum.VelocityConstraintMode.Plane
		drive.RelativeTo = Enum.ActuatorRelativeTo.World
		drive.VectorVelocity = Vector3.new(8, 24, 0.5)
		drive.LineVelocity = if opts.line == x then -12 elseif opts.line == y then 2 else 24
		if opts.line then drive.LineDirection = opts.line end
		drive.PlaneVelocity = opts.speed or Vector2.new(-12, 2)
		drive.MaxForce = opts.cap or 2000
		drive.ForceLimitsEnabled = true
		if opts.axes then
			drive.ForceLimitMode = Enum.ForceLimitMode.PerAxis
			drive.MaxPlanarAxesForce = Vector2.new(2000, 2000)
		end
		drive.Parent = body
	end
	if opts.late then PH.at(4, install) elseif not opts.free then install() end
end

arm("seed", {})
arm("clocked", {})
arm("free", {free = true})
arm("centre", {point = centre})
arm("origin", {point = zero})
arm("halfLever", {point = (offset + centre)/2})
arm("lineX", {line = x})
arm("lineY", {line = y})
arm("planeX", {speed = Vector2.new(-12, 0)})
arm("planeY", {speed = Vector2.new(0, 2)})
arm("perAxis", {axes = true})
arm("smallBudget", {cap = 0.24})
arm("middleBudget", {cap = 2.4})
arm("largeBudget", {cap = 24})
arm("unrotated", {rotation = CFrame.identity})
arm("box", {box = true, density = 0.1/3, point = offset - centre})
arm("heavier", {density = 1, cap = 20000})
arm("lateSlow", {late = true, drift = 8})
arm("lateMedium", {late = true, drift = 80})
arm("lateFast", {late = true, drift = 170})

for _, body in bodies do
	local p = body.CFrame:PointToObjectSpace(body.AssemblyCenterOfMass)
	PH.note(body.Name .. ".massCOM", string.format("%.9g %.9g %.9g %.9g", body.AssemblyMass, p.X, p.Y, p.Z))
end
PH.run()
group:Destroy()
workspace.Gravity = gravity
