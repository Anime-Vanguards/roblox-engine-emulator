-- physics: frames=120 context=server tags=mesh,editable-mesh,sheet,drop
-- An anchored two-triangle sheet mesh, 0.05 stud thick, is the only floor under a falling block and a falling ball.
local AssetService = game:GetService("AssetService")
local V = Vector3.new

local function meshPart(verts, tris, fidelity)
	local mesh = AssetService:CreateEditableMesh()
	local ids = {}
	for i, p in verts do ids[i] = mesh:AddVertex(p) end
	for _, t in tris do mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]) end
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = fidelity })
end

local sheet = meshPart({ V(-1, 0, -1), V(1, 0, -1), V(1, 0, 1), V(-1, 0, 1) }, { { 1, 3, 2 }, { 1, 4, 3 } }, Enum.CollisionFidelity.Default)
sheet.Name = "Sheet"
sheet.Anchored = true
sheet.Size = V(24, 0.05, 24)
sheet.Position = V(0, 0, 0)
sheet.Parent = workspace

local block = PH.part({ Name = "Block", Size = V(2, 2, 2), Position = V(-4, 6, 0) })
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(4, 6, 0) })
PH.trace(block)
PH.trace(ball)

PH.run()
