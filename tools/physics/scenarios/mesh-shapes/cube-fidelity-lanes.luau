-- physics: frames=120 context=server tags=mesh,editable-mesh,collision-fidelity,drop
-- A code-built 2-stud cube mesh drops corner-first onto a plate once per CollisionFidelity: Box, Hull, Default and PreciseConvexDecomposition.
local AssetService = game:GetService("AssetService")
local V = Vector3.new

local CUBE_V = { V(-1, -1, -1), V(1, -1, -1), V(1, 1, -1), V(-1, 1, -1), V(-1, -1, 1), V(1, -1, 1), V(1, 1, 1), V(-1, 1, 1) }
local CUBE_T = { { 1, 3, 2 }, { 1, 4, 3 }, { 5, 6, 7 }, { 5, 7, 8 }, { 1, 5, 8 }, { 1, 8, 4 }, { 2, 3, 7 }, { 2, 7, 6 }, { 1, 2, 6 }, { 1, 6, 5 }, { 4, 8, 7 }, { 4, 7, 3 } }

local function meshPart(verts, tris, fidelity)
	local mesh = AssetService:CreateEditableMesh()
	local ids = {}
	for i, p in verts do ids[i] = mesh:AddVertex(p) end
	for _, t in tris do mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]) end
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = fidelity })
end

PH.part({ Name = "Plate", Size = V(80, 2, 20), Position = V(0, -1, 0), Anchored = true })

local tilt = CFrame.Angles(math.rad(20), 0, math.rad(35))
for i, fidelity in { Enum.CollisionFidelity.Box, Enum.CollisionFidelity.Hull, Enum.CollisionFidelity.Default, Enum.CollisionFidelity.PreciseConvexDecomposition } do
	local part = meshPart(CUBE_V, CUBE_T, fidelity)
	part.Name = fidelity.Name
	part.Size = V(2, 2, 2)
	part.CFrame = CFrame.new(-24 + 16 * (i - 1), 5, 0) * tilt
	part.Parent = workspace
	PH.trace(part)
end

PH.run()
