-- physics: frames=150 context=server tags=mesh,editable-mesh,weld,assemblies
-- A tetrahedron mesh welded on top of a Part block drops as one assembly and topples on landing.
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

local base = PH.part({ Name = "Base", Size = V(2, 1, 2), CFrame = CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, 0.15) })
local tetra = meshPart({ V(1, 1, 1), V(1, -1, -1), V(-1, 1, -1), V(-1, -1, 1) }, { { 1, 2, 3 }, { 1, 4, 2 }, { 1, 3, 4 }, { 2, 4, 3 } }, Enum.CollisionFidelity.Hull)
tetra.Name = "Tetra"
tetra.Size = V(2, 2, 2)
tetra.CFrame = base.CFrame * CFrame.new(0.4, 1.5, 0)
tetra.Parent = workspace
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = base, tetra
weld.Parent = base
PH.trace(base)
PH.trace(tetra)

PH.run()
