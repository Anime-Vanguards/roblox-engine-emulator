-- physics: frames=120 context=server tags=mesh,editable-mesh,scale,drop
-- A cube mesh stretched to 6 x 1 x 2 studs (unlike its 2-stud mesh bounds) lands on its long edge beside an equal Part block.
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

PH.part({ Name = "Plate", Size = V(40, 2, 20), Position = V(0, -1, 0), Anchored = true })
local pose = CFrame.Angles(math.rad(40), 0, 0)

local mesh = meshPart(CUBE_V, CUBE_T, Enum.CollisionFidelity.Hull)
mesh.Name = "Mesh"
mesh.Size = V(6, 1, 2)
mesh.CFrame = CFrame.new(-6, 4, 0) * pose
mesh.Parent = workspace
PH.trace(mesh)

local block = PH.part({ Name = "Block", Size = V(6, 1, 2), CFrame = CFrame.new(6, 4, 0) * pose })
PH.trace(block)

PH.run()
