-- physics: frames=150 context=server tags=union,solid-modeling,subtract,drop
-- A plate with a 3-stud round hole cut by SubtractAsync (PreciseConvexDecomposition): one ball falls through the hole, one lands on the rim.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(40, 2, 40), Position = V(0, -11, 0), Anchored = true })

local plate = PH.part({ Name = "Plate", Size = V(12, 1, 12), Position = V(0, 0, 0), Anchored = true })
local cutter = PH.part({ Name = "Cutter", Shape = Enum.PartType.Cylinder, Size = V(3, 3, 3), CFrame = CFrame.Angles(0, 0, math.pi / 2), Anchored = true })
local ok, holed = pcall(plate.SubtractAsync, plate, { cutter }, Enum.CollisionFidelity.PreciseConvexDecomposition)
cutter:Destroy()
if ok and holed then
	plate:Destroy()
	holed.Name = "Holed"
	holed.Anchored = true
	holed.Parent = workspace
else
	PH.note("subtract", "unavailable")
end

local through = PH.part({ Name = "Through", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(0, 5, 0) })
local rim = PH.part({ Name = "Rim", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(1.9, 5, 0) })
PH.trace(through)
PH.trace(rim)

PH.run()
