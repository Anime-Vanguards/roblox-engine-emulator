-- physics: frames=60 context=server tags=triage,bounce,restitution
-- Studio: a 1.5-stud block that bounces off a unit-elastic pad while sliding at 14 studs/s, with or without friction, integrates the next 14 frames at 120 Hz at every birth residue; dropped straight down, or as a ball, it is back at 60 Hz at once. A block lifted off the pad by a velocity write holds 60 ticks at that write's stride (none at residue 0).
local V = Vector3.new
local P = PhysicalProperties.new
workspace.Gravity = 196.2
local function lane(name, z, opts)
	local pad = PH.part({ Name = name .. "_pad", Size = V(8, 1, 8), CFrame = CFrame.new(0, 0.5, z), Anchored = true, CustomPhysicalProperties = P(1, opts.padFriction or 0.3, 1, 1, 100) })
	local y = opts.startY or 10
	local b = PH.part({ Name = name .. "_block", Shape = opts.ball and Enum.PartType.Ball or Enum.PartType.Block, Size = opts.ball and V(2, 2, 2) or V(1.5, 1.5, 1.5), CFrame = CFrame.new(-2, y, z), CustomPhysicalProperties = opts.blockProps })
	b.AssemblyLinearVelocity = V(opts.vx or 14, 0, 0)
	if opts.lift then PH.at(opts.lift, function() b.AssemblyLinearVelocity = V(0, 50, 0) end) end
	PH.trace(b, name)
end
lane("Orig", 0, {})
lane("Straight", 20, { vx = 0 })
lane("Slick", 40, { padFriction = 0, blockProps = P(0.7, 0, 0.5, 100, 1) })
lane("Resting", 60, { vx = 0, startY = 1.75, lift = 5 })
lane("Ball", 80, { ball = true })

PH.run()
