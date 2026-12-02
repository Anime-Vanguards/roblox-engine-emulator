-- physics: frames=100 context=client tags=gravity,free-flight,stepping studio-version=0.747
-- All lanes share a height and creation phase. The far twins share the native clock witness's starting position.
workspace.Gravity = 196.2
local frames = 100
local height = math.max(32, workspace.FallenPartsDestroyHeight + 128 + 196.2 * (frames / 60) ^ 2)
local yaw = CFrame.Angles(0, math.rad(45), 0)
local roll = CFrame.Angles(0, 0, math.rad(45))
local diagonal = 1 / math.sqrt(2)

local function release(side, label, vx, vz, rotation, startZ)
	local part = PH.part({
		Name = "S" .. side .. label,
		Size = Vector3.new(side, side, side),
		CFrame = CFrame.new(0, height, startZ or 0) * (rotation or CFrame.new()),
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
		Transparency = 1,
	})
	part.AssemblyLinearVelocity = Vector3.new(vx, 0, vz)
	PH.trace(part)
end

PH.note("creationResidue", math.round(workspace.DistributedGameTime * 240) % 4)
for _, side in { 1, 2 } do
	for _, vx in { 0, 6, 10, 15, 30 } do
		release(side, "X" .. vx, vx, 0)
	end
	release(side, "NegativeX15", -15, 0)
	release(side, "Z15", 0, 15)
	for _, speed in { 15, 30 } do
		release(side, "Diagonal" .. speed, speed * diagonal, speed * diagonal)
	end
	release(side, "Yaw45X15", 15, 0, yaw)
	release(side, "Roll45X15", 15, 0, roll)
	release(side, "Roll45X0", 0, 0, roll)
end
release(1, "FarX0", 0, 0, nil, 16384)
release(1, "FarX15", 15, 0, nil, 16384)
PH.run(frames)
