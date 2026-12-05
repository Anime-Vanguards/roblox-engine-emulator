-- physics: frames=90 context=server tags=far-origin,offset-com,spin,mesh,editable-mesh
-- A right-triangle prism MeshPart (its centre of mass is off its bounding-box origin) spinning in flight with collisions off, at the origin, 10,000 and 50,000 studs out on X and Z, each spun at 12 rad/s about X and thrown up at 30 studs/s under normal gravity.
local AssetService = game:GetService("AssetService")
local V = Vector3.new
workspace.Gravity = 196.2
local verts = { V(-1, -1, -1), V(1, -1, -1), V(-1, 1, -1), V(-1, -1, 1), V(1, -1, 1), V(-1, 1, 1) }
local tris = { { 1, 3, 2 }, { 4, 5, 6 }, { 1, 2, 5 }, { 1, 5, 4 }, { 1, 4, 6 }, { 1, 6, 3 }, { 2, 3, 6 }, { 2, 6, 5 } }
local mesh = AssetService:CreateEditableMesh()
local ids = {}
for i, p in verts do ids[i] = mesh:AddVertex(p) end
for _, t in tris do mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]]) end
local template = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Default })
for _, d in { 0, 10000, 50000 } do
	local p = template:Clone()
	p.Name = "Prism" .. d
	p.Size = V(4, 3, 3)
	p.CanCollide = false
	p.CFrame = CFrame.new(d, 300, -d)
	p.Parent = workspace
	p.AssemblyLinearVelocity = V(0, 30, 0.5)
	p.AssemblyAngularVelocity = V(12, 0, 0)
	PH.trace(p)
end
PH.run()
