-- physics: frames=37 context=server tags=bounce,threshold,restitution studio-version=0.747
-- Approach a unit-elastic floor at five low normal speeds and trace which balls rebound.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

PH.part({
	Name = "Floor",
	Size = Vector3.new(120, 2, 120),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0, 1, 1, 1),
})

for lane, speed in { 0.5, 0.75, 1, 1.25, 4 } do
	local ball = PH.part({
		Name = "Ball" .. lane, Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(lane * 6, 1 + speed / 120, 0),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0, 1, 1, 1),
	})
	ball.AssemblyLinearVelocity = Vector3.new(0, -speed, 0)
	PH.trace(ball)
end

PH.run(37)
