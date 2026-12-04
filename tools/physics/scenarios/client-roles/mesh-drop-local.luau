-- physics: frames=120 context=client tags=client,mesh,editable-mesh,collision-fidelity,drop
-- A playing client builds a cube mesh and drops it corner-first onto a local plate as Hull and as Box fidelity.
local V = Vector3.new
local AssetService = game:GetService("AssetService")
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
for i, fidelity in { Enum.CollisionFidelity.Hull, Enum.CollisionFidelity.Box } do
	local part = meshPart(CUBE_V, CUBE_T, fidelity)
	part.Name = fidelity.Name
	part.Size = V(2, 2, 2)
	part.CFrame = CFrame.new(-8 + 16 * (i - 1), 5, 0) * CFrame.Angles(math.rad(20), 0, math.rad(35))
	part.Parent = workspace
	PH.trace(part)
end

PH.run()
