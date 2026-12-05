-- physics: frames=150 context=client tags=far-origin,cutscene,free-fall,impulse,rope
-- Cutscene props staged 50,000 studs out, as a cutscene set far from the map would be: four debris blocks pushed by ApplyImpulse at PH10 from a point onto a floor, a lamp swinging on a 6-stud RopeConstraint from an anchored beam, and a 0.2-stud-thin panel falling flat. All client-side.
local V = Vector3.new
workspace.Gravity = 196.2
local O = V(50000, 200, 50000)
local function at(x, y, z) return CFrame.new(O + V(x, y, z)) end
PH.part({ Name = "Floor", Size = V(80, 2, 80), CFrame = at(0, -1, 0), Anchored = true })
local debris = {}
for k = 1, 4 do
	local angle = k * math.pi / 2
	local p = PH.part({ Name = "Debris" .. k, Size = V(1.2, 0.8, 1.6), CFrame = at(math.cos(angle), 1.5, math.sin(angle)) * CFrame.Angles(0, angle, 0.3) })
	p.Anchored = true
	debris[k] = p
	PH.trace(p)
end
PH.at(10, function()
	for k, p in debris do
		local angle = k * math.pi / 2
		p.Anchored = false
		p:ApplyImpulse(V(math.cos(angle) * 30, 45, math.sin(angle) * 30) * p.AssemblyMass)
	end
end)
local beam = PH.part({ Name = "Beam", Size = V(1, 1, 10), CFrame = at(-15, 14, 0), Anchored = true })
local lamp = PH.part({ Name = "Lamp", Size = V(1.5, 1.5, 1.5), CFrame = at(-9, 14, 0) })
local a0 = Instance.new("Attachment")
a0.Parent = beam
local a1 = Instance.new("Attachment")
a1.Parent = lamp
local rope = Instance.new("RopeConstraint")
rope.Attachment0, rope.Attachment1, rope.Length = a0, a1, 6
rope.Parent = beam
PH.trace(lamp)
PH.trace(PH.part({ Name = "Panel", Size = V(4, 0.2, 3), CFrame = at(15, 10, 5) * CFrame.Angles(0.05, 0, 0) }))
PH.run()
