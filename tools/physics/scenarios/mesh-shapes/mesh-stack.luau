-- physics: frames=150 context=server tags=mesh,editable-mesh,stack,rest
-- Two Hull cube meshes stack on a plate: the lower settles and the upper lands offset by a quarter of its width.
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

PH.part({ Name = "Plate", Size = V(30, 2, 30), Position = V(0, -1, 0), Anchored = true })
for i, y in { 1.2, 4.5 } do
	local part = meshPart(CUBE_V, CUBE_T, Enum.CollisionFidelity.Hull)
	part.Name = if i == 1 then "Lower" else "Upper"
	part.Size = V(2, 2, 2)
	part.CFrame = CFrame.new(if i == 1 then 0 else 0.5, y, 0)
	part.Parent = workspace
	PH.trace(part)
end

PH.run()
