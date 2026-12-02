-- physics: frames=300 context=server tags=perf,ball,bowl perf chaotic studio-version=0.747
-- Drop 200 balls into a twenty-sided bowl and count how many remain inside.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(40, 2, 40),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.45, 0.12, 1, 1),
})

for i = 1, 20 do
	local angle = 2 * math.pi * i / 20
	local centre = Vector3.new(21 * math.cos(angle), 6.1, 21 * math.sin(angle))
	local towardCentre = CFrame.lookAt(centre, Vector3.new(0, centre.Y, 0))
	PH.part({
		Name = "Side" .. i, Anchored = true, Size = Vector3.new(10, 1.5, 25),
		CFrame = towardCentre * CFrame.Angles(math.rad(-36), 0, 0),
	})
end
local balls = {}
for i = 1, 200 do
	local ring = math.floor((i - 1) / 20)
	local angle = (i % 20 + 0.5 * (ring % 2)) * (2 * math.pi / 20)
	local ball = PH.part({
		Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(15 * math.cos(angle), 12 + ring * 2.1, 15 * math.sin(angle)),
	})
	balls[i] = ball
end
for _, i in { 1, 63, 117, 200 } do PH.trace(balls[i]) end
local function summarize()
	local inside, totalY = 0, 0
	for _, ball in balls do
		local p = ball.Position
		if p.X * p.X + p.Z * p.Z < 32 * 32 and p.Y > -1 then inside += 1 end
		totalY += p.Y
	end
	PH.note("inside", inside)
	PH.note("mean-y", totalY / #balls)
	PH.note("awake", workspace:GetNumAwakeParts())
end
for _, frame in { 1, 60, 180, 299 } do PH.at(frame, summarize) end

PH.run(300)
