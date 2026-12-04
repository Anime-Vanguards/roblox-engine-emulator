-- physics: frames=150 context=server tags=union,solid-modeling,collision-fidelity
-- The same L-shaped runtime union drops twice, once with Box collision fidelity and once with Hull.
local V = Vector3.new

PH.part({ Name = "Plate", Size = V(60, 2, 30), Position = V(0, -1, 0), Anchored = true })

for i, fidelity in { Enum.CollisionFidelity.Box, Enum.CollisionFidelity.Hull } do
	local x = -10 + 20 * (i - 1)
	local foot = PH.part({ Name = "Foot", Size = V(4, 1, 2), Position = V(x, 6, 0), Anchored = true })
	local leg = PH.part({ Name = "Leg", Size = V(1, 4, 2), Position = V(x - 1.5, 8.5, 0), Anchored = true })
	local ok, union = pcall(foot.UnionAsync, foot, { leg }, fidelity)
	foot:Destroy()
	leg:Destroy()
	if ok and union then
		union.Name = "L" .. fidelity.Name
		union.CFrame = union.CFrame * CFrame.Angles(0, 0, 0.3)
		union.Anchored = false
		union.Parent = workspace
		PH.trace(union)
	else
		PH.note("union-" .. fidelity.Name, "unavailable")
	end
end

PH.run()
