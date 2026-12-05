-- physics: frames=45 context=server tags=measurement,skateboard-platform,legacy,gravity
-- The same SkateboardPlatform boards at Gravity 50: upright, upside down, tilted 30 degrees about X and about Z, on its side, density 5, and a plain Part control. Together with skateboard-air this tells whether the board's own force scales with gravity.
local V = Vector3.new
workspace.Gravity = 50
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
lane("Heavy", { ClassName = "SkateboardPlatform", Size = V(2, 1, 4), CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5) })
lane("PlainPart", { Size = V(2, 1, 4) })
PH.run()
