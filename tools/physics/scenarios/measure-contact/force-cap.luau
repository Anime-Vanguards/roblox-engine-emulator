-- physics: frames=6 context=server tags=contact,threshold studio-version=0.747
-- Heavy balls created touching a floor face, approaching it straight down with no gravity, friction or bounce: a contact
-- that can stop the ball on its first step leaves it at rest; a capped contact force leaves part of the approach.
-- Momentum per lane runs from about 1e6 to 4e9 (mass times speed over a 60 Hz step: 4e8 to 3e11 force).
workspace.Gravity = 0
local lanes = {
	{ size = 200, density = 0.35, speed = 5 },
	{ size = 200, density = 0.35, speed = 10 },
	{ size = 200, density = 0.35, speed = 20 },
	{ size = 200, density = 0.35, speed = 30 },
	{ size = 200, density = 0.35, speed = 40 },
	{ size = 200, density = 0.35, speed = 55 },
	{ size = 200, density = 3.5, speed = 1 },
	{ size = 200, density = 3.5, speed = 2 },
	{ size = 200, density = 3.5, speed = 5 },
	{ size = 200, density = 3.5, speed = 10 },
	{ size = 50, density = 35, speed = 10 },
	{ size = 50, density = 35, speed = 50 },
	{ size = 20, density = 100, speed = 50 },
	{ size = 2, density = 100, speed = 50 },
}
for lane, input in lanes do
	local x, z = ((lane - 1) % 4 - 1.5) * 300, (math.floor((lane - 1) / 4) - 1.5) * 300
	local material = PhysicalProperties.new(input.density, 0, 0, 1, 1)
	PH.part({ Anchored = true, Size = Vector3.new(40, 2, 40), Position = Vector3.new(x, -1, z),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 1, 1) })
	local ball = PH.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * input.size,
		Position = Vector3.new(x, input.size / 2, z), CustomPhysicalProperties = material })
	ball.AssemblyLinearVelocity = Vector3.new(0, -input.speed, 0)
	PH.trace(ball, string.format("s%d_d%s_v%d", input.size, tostring(input.density), input.speed))
end
PH.run(6)
