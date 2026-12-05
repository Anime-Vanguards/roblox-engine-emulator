-- physics: frames=45 context=server tags=measurement,skateboard-platform,legacy,gravity
-- SkateboardPlatform boards falling in the air at Gravity 196.2, 30 studs apart, with no spin: upright, upside down (180 degrees about Z), tilted 30 degrees about X and about Z, on its side (90 about Z) and nose down (90 about X); density 0.3 and 5, a 4 x 1 x 8 board and the class's default 4 x 1.2 x 2; and a plain Part of the same size as a control.
local V = Vector3.new
workspace.Gravity = 196.2
local x = 0
local function lane(name, props)
	props.Name = name
	props.CFrame = CFrame.new(x, 300, 0) * (props.CFrame or CFrame.identity)
	x += 30
	PH.trace(PH.part(props))
end
lane("Upright", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4) })
lane("UpsideDown", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CFrame = CFrame.Angles(0, 0, math.pi) })
lane("TiltX30", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CFrame = CFrame.Angles(math.rad(30), 0, 0) })
lane("TiltZ30", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CFrame = CFrame.Angles(0, 0, math.rad(30)) })
lane("OnSide", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CFrame = CFrame.Angles(0, 0, math.pi / 2) })
lane("NoseDown", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CFrame = CFrame.Angles(math.pi / 2, 0, 0) })
lane("Light", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CustomPhysicalProperties = PhysicalProperties.new(0.3, 0.3, 0.5) })
lane("Heavy", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5) })
lane("Long", { ClassName = "SkateboardPlatform", Size = V(4, 1, 8) })
lane("DefaultSize", { ClassName = "SkateboardPlatform", Size = V(4, 1.2, 2) })
lane("PlainPart", { Size = V(2, 1, 4) })
PH.run()
