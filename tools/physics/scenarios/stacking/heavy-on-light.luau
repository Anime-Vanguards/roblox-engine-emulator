-- physics: frames=175 context=server tags=stacking,mass-ratio,stack chaotic studio-version=0.747
-- Drop a block of density 100 on an equal-volume block of density 0.1.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(100, 2, 100),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
})

local base = PH.part({
	Name = "Base",
	Size = Vector3.new(4, 3, 4),
	CFrame = CFrame.new(0, 1.5, 0),
	CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.55, 0, 1, 1),
})

local top = PH.part({
	Name = "Top",
	Size = Vector3.new(4, 3, 4),
	CFrame = CFrame.new(0.05, 7, 0),
	CustomPhysicalProperties = PhysicalProperties.new(100, 0.55, 0, 1, 1),
})

PH.trace(base)
PH.trace(top)

PH.note("top-base-mass-ratio", top.AssemblyMass / base.AssemblyMass)

local function reportBase()
	PH.note("base-present", base.Parent ~= nil)
	if base.Parent then
		local separation = base.Position - top.Position
		PH.note("base-cleared-contact", math.abs(separation.X) > 4 or math.abs(separation.Z) > 4)
		PH.note("base-below-floor", base.Position.Y < -1.5)
	end
end
PH.at(80, reportBase)
PH.at(170, reportBase)

PH.run(175)
