-- physics: frames=40 context=client tags=flight,spin,impulse studio-version=0.747
-- Both cubes start at rest. The two inputs specify the same spin about the cube's Y axis.
local function cube(name, x)
	return PH.part({
		Name = name,
		Size = Vector3.new(2, 2, 2),
		CFrame = CFrame.new(x, 500, 0),
		CanCollide = false,
	})
end

workspace.Gravity = 196.2
local written = cube("Written", 0)
local impulsed = cube("Impulsed", 10)
written.AssemblyAngularVelocity = Vector3.new(0, 6, 0)
impulsed:ApplyAngularImpulse(Vector3.new(0, 4, 0) * impulsed.AssemblyMass)

local function spins()
	return string.format("%.17g %.17g", written.AssemblyAngularVelocity.Y, impulsed.AssemblyAngularVelocity.Y)
end

PH.note("creationResidue", math.round(workspace.DistributedGameTime * 240) % 4)
PH.note("mass", impulsed.AssemblyMass)
PH.note("immediateSpin", spins())
PH.trace(written)
PH.trace(impulsed)
PH.watch(game:GetService("RunService").Heartbeat, "heartbeatSpin", spins)
PH.run(40)
PH.note("finalSpin", spins())
