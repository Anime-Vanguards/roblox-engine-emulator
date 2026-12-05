-- physics: frames=30 context=server tags=triage,hinge,limit,contact,spin
-- Studio: a light block spinning at -4.67 rad/s lands twice on a beam resting at its -18 degree hinge stop and leaves the second contact at v (15.372, 4.393), w -21.47 (birth residue 0); on an anchored plank in the same pose it does the same, so the hinge plays no part.
local V = Vector3.new
local BEAM_Q = CFrame.new(0, 0, 0, 0, 0, -0.165047599, 0.986285596)
local LIGHT = PhysicalProperties.new(0.1, 0.5, 0)
local function light(z)
	local w = PH.part({ Name = "Light", Size = Vector3.one, CFrame = CFrame.new(-2.64915562, 14.8467817, z) * CFrame.new(0, 0, 0, 0, 0, -0.385366695, 0.922763509), CustomPhysicalProperties = LIGHT })
	w.AssemblyLinearVelocity = V(10.0132418, 0.108046651, 0)
	w.AssemblyAngularVelocity = V(0, 0, -4.66700888)
	return w
end
-- Jointed: the beam on its hinge at the -18 degree stop, held there by the heavy weight.
do
	local z = 0
	local pin = PH.part({ Name = "Pivot", Size = Vector3.one, Position = V(0, 12, z), Anchored = true, CanCollide = false })
	local beam = PH.part({ Name = "Beam", Size = V(12, 0.5, 3), CFrame = CFrame.new(0, 12, z) * BEAM_Q })
	local a0, a1 = Instance.new("Attachment", pin), Instance.new("Attachment", beam)
	a0.Orientation, a1.Orientation = V(0, 90, 0), V(0, 90, 0)
	local h = Instance.new("HingeConstraint")
	h.Attachment0, h.Attachment1 = a0, a1
	h.LimitsEnabled, h.LowerAngle, h.UpperAngle = true, -18, 18
	h.Parent = pin
	local heavy = PH.part({ Name = "Heavy", Size = Vector3.one, CFrame = CFrame.new(4.19924021, 11.3000765, z) * CFrame.new(0, 0, 0, 0, 0, -0.170766895, 0.985311456), CustomPhysicalProperties = PhysicalProperties.new(100, 0.5, 0) })
	PH.trace(beam, "Jointed-beam")
	PH.trace(heavy, "Jointed-heavy")
	PH.trace(light(z), "Jointed-light")
end
-- Anchored: the same plank pose, anchored, no joint and no heavy weight.
do
	local z = 20
	PH.part({ Name = "Plank", Size = V(12, 0.5, 3), CFrame = CFrame.new(0, 12, z) * BEAM_Q, Anchored = true })
	PH.trace(light(z), "Anchored-light")
end
PH.run()
