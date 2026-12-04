-- physics: frames=180 context=server tags=mesh,editable-mesh,rolling,ramp
-- A ball rolls down an anchored wedge-shaped mesh ramp (Default fidelity) and onto the floor.
local AssetService = game:GetService("AssetService")
local V = Vector3.new

local function meshPart(verts, tris, fidelity)
	local mesh = AssetService:CreateEditableMesh()
	local ids = {}
	for i, p in verts do ids[i] = mesh:AddVertex(p) end
	for _, t in tris do mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]) end
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = fidelity })
end

-- Right-triangle prism: high end at -x, low end at +x, width along z.
local verts = { V(-1, -1, -1), V(1, -1, -1), V(-1, 1, -1), V(-1, -1, 1), V(1, -1, 1), V(-1, 1, 1) }
local tris = { { 1, 3, 2 }, { 4, 5, 6 }, { 1, 2, 5 }, { 1, 5, 4 }, { 1, 4, 6 }, { 1, 6, 3 }, { 2, 3, 6 }, { 2, 6, 5 } }

PH.part({ Name = "Floor", Size = V(80, 2, 20), Position = V(10, -1, 0), Anchored = true })
local ramp = meshPart(verts, tris, Enum.CollisionFidelity.Default)
ramp.Name = "Ramp"
ramp.Anchored = true
ramp.Size = V(16, 6, 6)
ramp.Position = V(0, 3, 0)
ramp.Parent = workspace

local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(-6.5, 6.8, 0) })
PH.trace(ball)

PH.run()
