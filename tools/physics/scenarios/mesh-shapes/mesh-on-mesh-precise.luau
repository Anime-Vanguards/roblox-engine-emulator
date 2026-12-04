-- physics: frames=180 context=server tags=mesh,editable-mesh,concave,collision-fidelity,mesh-pair
-- Two free L-shaped meshes fall onto each other, as PreciseConvexDecomposition in one lane and as Hull in the other, so the upper L lands in the lower L's inner corner and both settle.
local AssetService = game:GetService("AssetService")
local V = Vector3.new

-- Extrude a 2D polygon (x, y) along z; capTris index the polygon.
local function prism(poly, capTris, depth)
	local verts, tris = {}, {}
	local n = #poly
	for i, p in poly do
		verts[i] = V(p[1], p[2], -depth / 2)
		verts[i + n] = V(p[1], p[2], depth / 2)
	end
	for _, t in capTris do
		table.insert(tris, { t[1], t[3], t[2] })
		table.insert(tris, { t[1] + n, t[2] + n, t[3] + n })
	end
	for i = 1, n do
		local j = i % n + 1
		table.insert(tris, { i, j, j + n })
		table.insert(tris, { i, j + n, i + n })
	end
	return verts, tris
end

local function meshPart(verts, tris, fidelity)
	local mesh = AssetService:CreateEditableMesh()
	local ids = {}
	for i, p in verts do ids[i] = mesh:AddVertex(p) end
	for _, t in tris do mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]) end
	return AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = fidelity })
end

-- L outline centred on its bounds: a floor arm and a wall arm, each one unit thick.
local L = { { -1.5, -1.5 }, { 1.5, -1.5 }, { 1.5, -0.5 }, { -0.5, -0.5 }, { -0.5, 1.5 }, { -1.5, 1.5 } }
local LT = { { 1, 2, 3 }, { 1, 3, 4 }, { 1, 4, 6 }, { 4, 5, 6 } }

PH.part({ Name = "Floor", Size = V(60, 2, 20), Position = V(0, -1, 0), Anchored = true })

for i, fidelity in { Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.CollisionFidelity.Hull } do
	local x = -10 + 20 * (i - 1)
	local verts, tris = prism(L, LT, 2)
	local lower = meshPart(verts, tris, fidelity)
	lower.Name = "Lower" .. fidelity.Name
	lower.Size = V(3, 3, 2)
	lower.CFrame = CFrame.new(x, 1.6, 0)
	lower.Parent = workspace
	local upper = meshPart(verts, tris, fidelity)
	upper.Name = "Upper" .. fidelity.Name
	upper.Size = V(3, 3, 2)
	upper.CFrame = CFrame.new(x + 0.4, 6, 0.2) * CFrame.Angles(0, 0, math.rad(200))
	upper.Parent = workspace
	PH.trace(lower)
	PH.trace(upper)
end

PH.run()
