-- physics: frames=78 context=server tags=assemblies,weld,impact studio-version=0.747
-- Collide two free Weld compounds at unequal speeds and trace their separation and spin.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local left = PH.part({
	Name = "Left",
	Size = Vector3.new(3, 3, 3),
	CFrame = CFrame.new(-10, 6, 0),
})

local tip = PH.part({
	Name = "Tip",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(-8, 7.7, 0),
})

local joint = Instance.new("Weld")
joint.Part0 = left
joint.Part1 = tip
joint.C0 = left.CFrame:ToObjectSpace(tip.CFrame)
joint.Parent = left

local right = PH.part({
	Name = "Right",
	Size = Vector3.new(3, 3, 3),
	CFrame = CFrame.new(10, 6, 0),
})

local foot = PH.part({
	Name = "Foot",
	Size = Vector3.new(2, 2, 2),
	CFrame = CFrame.new(8, 4.7, 0),
})

local otherJoint = Instance.new("Weld")
otherJoint.Part0 = right
otherJoint.Part1 = foot
otherJoint.C0 = right.CFrame:ToObjectSpace(foot.CFrame)
otherJoint.Parent = right

left.AssemblyLinearVelocity = Vector3.new(20, 0, 0)

right.AssemblyLinearVelocity = Vector3.new(-12, 0, 0)

PH.trace(left)
PH.trace(tip)
PH.trace(right)
PH.trace(foot)

PH.run(78)
