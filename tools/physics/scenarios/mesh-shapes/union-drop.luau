-- physics: frames=150 context=server tags=union,solid-modeling,drop
-- A runtime UnionAsync of a bar and a post drops tilted onto a plate and settles.
local V = Vector3.new

PH.part({ Name = "Plate", Size = V(40, 2, 40), Position = V(0, -1, 0), Anchored = true })

local bar = PH.part({ Name = "Bar", Size = V(5, 1, 1), Position = V(0, 6, 0), Anchored = true })
local post = PH.part({ Name = "Post", Size = V(1, 3, 1), Position = V(2, 7, 0), Anchored = true })
local ok, union = pcall(bar.UnionAsync, bar, { post })
bar:Destroy()
post:Destroy()
if ok and union then
	union.Name = "Union"
	union.CFrame = union.CFrame * CFrame.Angles(0.2, 0, 0.1)
	union.Anchored = false
	union.Parent = workspace
	PH.trace(union)
else
	PH.note("union", "unavailable")
end

PH.run()
