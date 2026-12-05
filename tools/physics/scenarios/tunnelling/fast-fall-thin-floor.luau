-- physics: frames=60 context=server tags=tunnelling,high-speed,thin-part,free-fall
-- Parts start 20 studs above an anchored floor 0.1 studs thick, already falling: 2-stud blocks at 200, 500 and 1000 studs/s, a 1-stud ball at 500 and a flat 4 x 0.2 x 4 plate at 500. A falling part that skips through a thin floor in one step, as debris from a height might.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(80, 0.1, 80), CFrame = CFrame.new(0, -0.05, 0), Anchored = true })
local function drop(name, props, x, speed)
	props.Name = name
	props.CFrame = CFrame.new(x, 20, 0)
	local p = PH.part(props)
	p.AssemblyLinearVelocity = V(0, -speed, 0)
	PH.trace(p)
end
drop("Block200", { Size = V(2, 2, 2) }, -24, 200)
drop("Block500", { Size = V(2, 2, 2) }, -12, 500)
drop("Block1000", { Size = V(2, 2, 2) }, 0, 1000)
drop("Ball500", { Shape = Enum.PartType.Ball, Size = V(1, 1, 1) }, 12, 500)
drop("Plate500", { Size = V(4, 0.2, 4) }, 24, 500)
PH.run()
