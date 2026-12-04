-- physics: frames=150 context=server tags=rope,restitution,constraint-props
-- Two weights drop 6 studs before their 4-stud ropes go taut, with rope Restitution 0.6 and 0.
local V = Vector3.new

for i, restitution in { 0.6, 0 } do
	local z = -6 + 12 * (i - 1)
	local hook = PH.part({ Name = "Hook" .. i, Size = V(1, 1, 1), Position = V(0, 20, z), Anchored = true, CanCollide = false })
	local weight = PH.part({ Name = "Weight" .. i, Size = V(2, 2, 2), Position = V(0, 21, z), CanCollide = false })
	local a0 = Instance.new("Attachment", hook)
	local a1 = Instance.new("Attachment", weight)
	local rope = Instance.new("RopeConstraint")
	rope.Attachment0, rope.Attachment1 = a0, a1
	rope.Length = 4
	rope.Restitution = restitution
	rope.Parent = hook
	PH.trace(weight)
end

PH.run()
