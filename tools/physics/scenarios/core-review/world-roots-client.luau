-- physics: frames=40 context=client tags=worldmodel,scope studio-version=0.747
local server = game:GetService("RunService"):IsServer()
local storage = game:GetService("ReplicatedStorage")
local view = Instance.new("ViewportFrame")
view.Parent = game:GetService("StarterGui")
local function world(parent)
    local model = Instance.new("WorldModel")
    model.Parent = parent
    return model
end
local worldA, worldB, worldC = world(workspace), world(view), world(storage)
local old = workspace.Gravity
workspace.Gravity = 24
local function part(parent, x, label)
    local p = PH.part({Name = label, Position = Vector3.new(x, 500, 0), Size = Vector3.one * 2, CanCollide = false}, parent)
    if server and parent == workspace then p:SetNetworkOwner(nil) end
    p.AssemblyLinearVelocity = Vector3.new(2, 0, 0)
    return PH.trace(p, label)
end
local active = part(workspace, 0, "Workspace")
local nested = part(worldA, 10, "WorldModelInWorkspace")
local preview = part(worldB, 20, "WorldModelInViewport")
local stored = part(worldC, 30, "WorldModelInStorage")
PH.at(25, function()
    preview.Parent = workspace
    if server then preview:SetNetworkOwner(nil) end
end)
PH.run(40)
for _, object in { active, preview, worldA, worldC, view } do object:Destroy() end
workspace.Gravity = old
