-- physics: frames=150 context=server tags=mesh,editable-mesh,hull,drop
-- A code-built tetrahedron mesh (Hull fidelity) lands on one vertex and tumbles onto a face.
local AssetService = game:GetService("AssetService")
local V = Vector3.new

local function meshPart(verts, tris, fidelity)
	local mesh = AssetService:CreateEditableMesh()
	local ids = {}
	for i, p in verts do ids[i] = mesh:AddVertex(p) end
	for _, t in tris do mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]) end
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = fidelity })
end

PH.part({ Name = "Plate", Size = V(40, 2, 40), Position = V(0, -1, 0), Anchored = true })

local tetra = meshPart({ V(1, 1, 1), V(1, -1, -1), V(-1, 1, -1), V(-1, -1, 1) }, { { 1, 2, 3 }, { 1, 4, 2 }, { 1, 3, 4 }, { 2, 4, 3 } }, Enum.CollisionFidelity.Hull)
tetra.Name = "Tetra"
tetra.Size = V(3, 3, 3)
tetra.CFrame = CFrame.new(0, 6, 0) * CFrame.Angles(0.3, 0.2, 0.1)
tetra.Parent = workspace
PH.trace(tetra)

PH.run()
