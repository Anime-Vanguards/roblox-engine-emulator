-- What a 0.748 client and server changed of what a game script may use (captured on 0.748): DoubleSided of the six handle adornments that
-- have it reads and writes (0.747: RobloxScript), and Humanoid.UsesAvatarCollider is there, read and never written.
local function Try(Function)
	return P.try(Function)
end
for _, Class in { "BoxHandleAdornment", "ConeHandleAdornment", "CylinderHandleAdornment", "ImageHandleAdornment", "PyramidHandleAdornment", "SphereHandleAdornment", "LineHandleAdornment", "WireframeHandleAdornment" } do
	local Object = Instance.new(Class) :: any
	local Line = { Try(function()
		return Object.DoubleSided
	end) }
	for _, Value in { true, {}, 0, "x", false } :: { any } do
		table.insert(Line, Try(function()
			Object.DoubleSided = Value
			return Object.DoubleSided
		end))
	end
	table.insert(Line, "nil " .. Try(function()
		Object.DoubleSided = nil
		return Object.DoubleSided
	end))
	table.insert(Line, "clone " .. Try(function()
		Object.DoubleSided = true
		return Object:Clone().DoubleSided, Object:IsPropertyModified("DoubleSided")
	end))
	table.insert(Line, "reset " .. Try(function()
		Object:ResetPropertyToDefault("DoubleSided")
		return Object.DoubleSided, Object:GetStyled("DoubleSided"), Object.doubleSided
	end))
	print(Class, table.concat(Line, " | "))
	local Changes = {}
	local Connected = Try(function()
		Object:GetPropertyChangedSignal("DoubleSided"):Connect(function()
			table.insert(Changes, "signal")
		end)
	end)
	Object.Changed:Connect(function(Name)
		table.insert(Changes, "Changed " .. Name)
	end)
	pcall(function()
		Object.DoubleSided = true
		Object.DoubleSided = true
	end)
	task.wait()
	print(Class, "events", Connected, table.concat(Changes, " "))
end
local Model = Instance.new("Model")
local Root = Instance.new("Part")
Root.Name = "HumanoidRootPart"
Root.Anchored = true
Root.Parent = Model
local Rigged = Instance.new("Humanoid") :: any
Rigged.Parent = Model
Model.Parent = workspace
for _, Humanoid in { Instance.new("Humanoid"), Rigged } :: { any } do
	print("UsesAvatarCollider", Try(function()
		return Humanoid.UsesAvatarCollider, Humanoid.usesAvatarCollider, Humanoid:IsPropertyModified("UsesAvatarCollider"), Humanoid:GetStyled("UsesAvatarCollider")
	end), Try(function()
		Humanoid.UsesAvatarCollider = false
	end), Try(function()
		Humanoid.UsesAvatarCollider = {}
	end), Try(function()
		Humanoid:ResetPropertyToDefault("UsesAvatarCollider")
	end), Try(function()
		return typeof(Humanoid:GetPropertyChangedSignal("UsesAvatarCollider")), Humanoid:Clone().UsesAvatarCollider
	end))
end
Model:Destroy()
