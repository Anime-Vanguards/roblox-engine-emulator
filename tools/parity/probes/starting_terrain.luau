-- The writes the Terrain, a BasePart every Workspace lists, keeps nothing of: no error and no Changed, once the value is cast.
local Terrain = workspace.Terrain :: any
local Fired = {}
Terrain.Changed:Connect(function(Property)
	table.insert(Fired, Property)
end)
local function Try(Name, f)
	table.clear(Fired)
	local Result = table.pack(pcall(f))
	for Index = 1, Result.n do
		Result[Index] = tostring(Result[Index])
	end
	task.wait()
	print(Name, table.concat(Result, " ", 1, Result.n), "{" .. table.concat(Fired, " ") .. "}")
end
for _, Case in {
	{ "Name", "Other" }, { "Archivable", false }, { "Anchored", false }, { "Locked", false }, { "Transparency", 0.5 }, { "Size", Vector3.new(1, 2, 3) },
	{ "CFrame", CFrame.new(1, 2, 3) }, { "Position", Vector3.new(1, 2, 3) }, { "Orientation", Vector3.new(1, 2, 3) }, { "Rotation", Vector3.new(10, 20, 30) },
	{ "CanCollide", false }, { "Material", Enum.Material.Neon }, { "Reflectance", 0.5 }, { "Velocity", Vector3.new(1, 2, 3) }, { "RotVelocity", Vector3.new(1, 2, 3) },
	{ "BrickColor", BrickColor.new("Bright blue") }, { "brickColor", BrickColor.new("Bright blue") }, { "Color", Color3.new(0, 0, 1) },
	{ "BrickColor", BrickColor.new("Bright red") }, { "CanQuery", false }, { "CanTouch", false }, { "CastShadow", false }, { "name", "Other" },
	{ "anchored", false }, { "position", Vector3.new(1, 1, 1) },
} do
	local Property, Value = Case[1], Case[2]
	Try(`{Property} = {Value}`, function()
		Terrain[Property] = Value
		return Terrain[Property], Terrain.Color
	end)
end
Try("PivotTo", function()
	Terrain:PivotTo(CFrame.new(1, 2, 3))
	return Terrain:GetPivot(), Terrain.CFrame
end)
for _, Name in { "Name", "Archivable", "Anchored", "Locked", "Transparency", "Size", "CFrame", "Position", "CanCollide", "Material", "Reflectance", "Orientation", "Velocity", "BrickColor" } do
	Try("table " .. Name, function()
		Terrain[Name] = {}
	end)
	Try("instance " .. Name, function()
		Terrain[Name] = workspace
	end)
	Try("nil " .. Name, function()
		Terrain[Name] = nil
	end)
end
