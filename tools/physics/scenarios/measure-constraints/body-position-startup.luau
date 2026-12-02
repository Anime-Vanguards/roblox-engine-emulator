-- physics: frames=12 context=server tags=measurement,legacy,body-position,stepping studio-version=0.747
local gravity = workspace.Gravity
workspace.Gravity = 0
local group = Instance.new("Folder", workspace)
local lanes = 0

local function lane(label, options)
	local origin = Vector3.new(0, 0, lanes * 8)
	lanes += 1
	local side = options.side or 1
	local body = PH.part({ Name = label }, group)
	body.Size = Vector3.one * side
	body.Position = origin
	body.CanCollide = options.original == true
	if options.mass then
		body.CustomPhysicalProperties = PhysicalProperties.new(options.mass / side^3, 0, 0)
	end
	body:SetNetworkOwner(nil)

	local drive = Instance.new("BodyPosition")
	if not options.original then
		drive.Position = origin + Vector3.yAxis * (options.gap or 50)
		drive.P = options.p or drive.P
		drive.D = options.d or drive.D
		if not options.plain then
			drive.MaxForce = Vector3.yAxis * (options.cap or 4000)
			-- A 1 stud/s² force on the unregulated X axis measures this body's elapsed time and step lengths.
			local witness = Instance.new("BodyForce")
			witness.Force = Vector3.xAxis * body.AssemblyMass
			witness.Parent = body
		end
	end
	drive.Parent = body
	body.AssemblyLinearVelocity = Vector3.yAxis * (options.speed or 0)
	PH.trace(body, label)
	PH.note(label .. ".setup", string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g",
		side, body.AssemblyMass, drive.Position.Y - origin.Y, drive.P, drive.D, drive.MaxForce.Y, body.AssemblyLinearVelocity.Y))
end

lane("original", { original = true })
lane("plain", { plain = true })
lane("measured", {})
for _, cap in { 1000, 2600, 2674, 2688, 2702, 4000, 7950, 8064, 8180, 12000 } do
	lane("cap" .. cap, { cap = cap, gap = 500 })
end
for _, gap in { 1, 3, 8, 20, 50 } do
	lane("short" .. gap, { gap = gap })
	lane("highCap" .. gap, { gap = gap, cap = 1e7 })
end
for _, speed in { 0, 47, 49, 80, 143, 145, 180 } do
	lane("free" .. speed, { speed = speed, cap = 0 })
	lane("weak" .. speed, { speed = speed, gap = 500, cap = 16 })
end
lane("halfSize", { side = 0.5, mass = 0.7 })
lane("doubleSize", { side = 2, mass = 0.7 })
lane("tripleSize", { side = 3, mass = 0.7 })
lane("doubleMass", { mass = 1.4 })
lane("doubleMassForce", { mass = 1.4, cap = 8000 })
lane("lowGain", { p = 100, d = 0, gap = 500 })
lane("highD", { p = 10000, d = 2500, gap = 500 })
lane("noD", { p = 10000, d = 0 })

local clock = PH.part({ Name = "clock", Size = Vector3.one, Position = Vector3.new(0, 20, -8), CanCollide = false }, group)
clock:SetNetworkOwner(nil)
clock.AssemblyLinearVelocity = Vector3.xAxis * 12
PH.trace(clock, "clock")
PH.run()
group:Destroy()
workspace.Gravity = gravity
